"""Validate generated questions before persistence; no provider or HTTP dependencies."""
import re


_LIGATURES = str.maketrans({
    '\ufb00': 'ff', '\ufb01': 'fi', '\ufb02': 'fl', '\ufb03': 'ffi',
    '\ufb04': 'ffl', '\ufb05': 'st', '\ufb06': 'st',
})


def _source_quote(evidence, text):
    # Expand PDF typography only, not arbitrary compatibility characters such
    # as superscripts that can change the meaning of programming expressions.
    expanded, offsets = [], []
    for index, character in enumerate(text):
        replacement = character.translate(_LIGATURES)
        expanded.append(replacement)
        offsets.extend([index] * len(replacement))
    pattern = r'\s+'.join(re.escape(word) for word in evidence.translate(_LIGATURES).split())
    for match in re.finditer(pattern, ''.join(expanded)):
        start, end = match.span()
        # Do not accept a quote that includes only part of an expanded glyph.
        if start and offsets[start] == offsets[start - 1]:
            continue
        if end < len(offsets) and offsets[end] == offsets[end - 1]:
            continue
        return text[offsets[start]:offsets[end - 1] + 1]
    return None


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
        # Accept line wrapping and Latin ligatures, then retain the exact
        # original source span for the saved review evidence.
        quote = next((quote for i in ids
                      if (quote := _source_quote(evidence, by_id[i]['text'])) is not None), None)
        if quote is None:
            raise ValueError('Unsupported evidence')
        q['evidence'] = quote
    return questions
