import unittest

from quiz_validation import validate_questions


class EvidenceWhitespaceTests(unittest.TestCase):
    def question(self, evidence, ids=None):
        return {'question': 'What does assignment do?',
                'options': ['Stores a value', 'Deletes Python', 'Opens a file', 'Stops execution'],
                'answer_index': 0, 'explanation': 'Assignment stores a value.',
                'source_ids': ids or ['source'], 'evidence': evidence}

    def test_pdf_line_wrapping_preserves_original_evidence(self):
        text = 'Assignment stores\na value in\t a variable.'
        result = validate_questions({'questions': [self.question(
            'Assignment stores a value in a variable.')]}, 1, [{'id': 'source', 'text': text}])
        self.assertEqual(result[0]['evidence'], text)

    def test_changed_words_case_and_punctuation_still_rejected(self):
        text = 'Assignment stores a value in a variable.'
        for evidence in ('Assignment removes a value in a variable.',
                         'assignment stores a value in a variable.',
                         'Assignment stores a value, in a variable.'):
            with self.subTest(evidence=evidence), self.assertRaises(ValueError):
                validate_questions({'questions': [self.question(evidence)]}, 1,
                                   [{'id': 'source', 'text': text}])

    def test_evidence_cannot_cross_sources(self):
        with self.assertRaises(ValueError):
            validate_questions({'questions': [self.question(
                'Assignment stores a value in a variable.', ['source', 'other'])]}, 1,
                [{'id': 'source', 'text': 'Assignment stores'},
                 {'id': 'other', 'text': 'a value in a variable.'}])

    def test_unknown_source_and_short_evidence_still_rejected(self):
        for evidence, ids in [('Assignment stores a value.', ['unknown']), ('a value', ['source'])]:
            with self.subTest(evidence=evidence), self.assertRaises(ValueError):
                validate_questions({'questions': [self.question(evidence, ids)]}, 1,
                                   [{'id': 'source', 'text': 'Assignment stores a value.'}])
