"""Validate generated questions before persistence; no provider or HTTP dependencies."""
import re


def validate_questions(payload, count, sources):
    if not isinstance(payload, dict):
        raise ValueError('Invalid quiz object')
    questions = payload.get('questions')
    if not isinstance(questions, list) or not 1 <= len(questions) <= count:
        raise ValueError('Wrong question count')
    by_id = {s['id']: s for s in sources}
    seen = set()
    for q in questions:
        if not isinstance(q, dict):
            raise ValueError('Invalid question object')
        for name in ('question', 'explanation', 'evidence'):
            if not isinstance(q.get(name), str) or not q[name].strip() or len(q[name]) > 4000:
                raise ValueError('Invalid text')
        stem = q['question'].strip().casefold()
        if stem in seen:
            raise ValueError('Repeated question')
        seen.add(stem)
        options = q.get('options')
        if (not isinstance(options, list) or len(options) != 4 or
                any(not isinstance(o, str) or not o.strip() or len(o) > 1000 for o in options) or
                len({o.strip().casefold() for o in options}) != 4):
            raise ValueError('Invalid options')
        if type(q.get('answer_index')) is not int or not 0 <= q['answer_index'] < 4:
            raise ValueError('Invalid answer')
        ids = q.get('source_ids')
        if not isinstance(ids, list) or not ids or any(not isinstance(i, str) or i not in by_id for i in ids):
            raise ValueError('Invalid sources')
        evidence = q['evidence'].strip()
        if len(evidence) < 12:
            raise ValueError('Unsupported evidence')
        # PDF extraction wraps lines. Accept whitespace-only differences, then
        # retain the exact original source span for the saved review evidence.
        pattern = r'\s+'.join(re.escape(word) for word in evidence.split())
        match = next((match for i in ids
                      if (match := re.search(pattern, by_id[i]['text']))), None)
        if match is None:
            raise ValueError('Unsupported evidence')
        q['evidence'] = match.group(0)
    return questions
