import io
import unittest
from zipfile import ZipFile
from xml.sax.saxutils import escape

from errors import ApiError
from ingestion import extract_chunks


def document(body):
    stream = io.BytesIO()
    with ZipFile(stream, 'w') as archive:
        archive.writestr('word/document.xml',
            '<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">'
            '<w:body>' + body + '</w:body></w:document>')
    return stream.getvalue()


class DocxTests(unittest.TestCase):
    def test_paragraphs_and_tables_are_available_for_retrieval(self):
        text = 'Mitosis produces two identical daughter cells. ' * 3
        data = document('<w:p><w:r><w:t>' + escape(text) + '</w:t></w:r></w:p>'
            '<w:tbl><w:tr><w:tc><w:p><w:r><w:t>Table evidence</w:t></w:r>'
            '</w:p></w:tc></w:tr></w:tbl>')
        chunks = extract_chunks(data, 'BIOLOGY.DOCX')
        self.assertIn(text.strip(), chunks[0]['content'])
        self.assertIn('Table evidence', chunks[0]['content'])
        self.assertEqual(chunks[0]['page'], 1)

    def test_corrupt_empty_and_non_word_archives_are_rejected(self):
        stream = io.BytesIO()
        with ZipFile(stream, 'w') as archive:
            archive.writestr('other.xml', 'not word')
        for data in [b'not a zip', stream.getvalue(), document('<w:p/>'), document('<broken>')]:
            with self.subTest(data=data[:12]), self.assertRaises(ApiError):
                extract_chunks(data, 'notes.docx')

    def test_expanded_archive_size_is_bounded(self):
        stream = io.BytesIO()
        with ZipFile(stream, 'w') as archive:
            archive.writestr('large.bin', b'x' * (20 * 1024 * 1024 + 1))
        with self.assertRaisesRegex(ApiError, 'too large'):
            extract_chunks(stream.getvalue(), 'large.docx')
