from io import BytesIO
from zipfile import ZipFile
from xml.etree import ElementTree
from pypdf import PdfReader
from errors import ApiError


def extract_docx(data):
    try:
        with ZipFile(BytesIO(data)) as archive:
            if sum(entry.file_size for entry in archive.infolist()) > 20 * 1024 * 1024:
                raise ApiError('DOCX contents are too large. Split the document into smaller files.')
            info = archive.getinfo('word/document.xml')
            if info.file_size > 8 * 1024 * 1024:
                raise ApiError('DOCX text is too large. Split the document into smaller files.')
            root = ElementTree.fromstring(archive.read(info))
        ns = '{http://schemas.openxmlformats.org/wordprocessingml/2006/main}'
        body = root.find(ns + 'body')
        if body is None:
            raise ValueError('Missing document body')
        paragraphs = []
        # Paragraphs inside table cells are included in document order.
        for paragraph in body.iter(ns + 'p'):
            parts = []
            for node in paragraph.iter():
                if node.tag == ns + 't':
                    parts.append(node.text or '')
                elif node.tag == ns + 'tab':
                    parts.append('\t')
                elif node.tag in (ns + 'br', ns + 'cr'):
                    parts.append('\n')
            paragraphs.append(''.join(parts))
        return '\n'.join(paragraphs)
    except ApiError:
        raise
    except Exception as exc:
        raise ApiError('Unable to read this DOCX. Use a valid, unencrypted .docx document.') from exc


def extract_chunks(data, filename):
    if filename.lower().endswith('.txt'):
        try:
            pages = [(1, data.decode('utf-8-sig'))]
        except UnicodeDecodeError as exc:
            raise ApiError('TXT files must use UTF-8 encoding.') from exc
    elif filename.lower().endswith('.docx'):
        # DOCX has no stable page layout; citations use logical page 1.
        pages = [(1, extract_docx(data))]
    elif filename.lower().endswith('.pdf'):
        try:
            reader = PdfReader(BytesIO(data))
            if reader.is_encrypted:
                raise ApiError('Upload an unencrypted PDF.')
            if len(reader.pages) > 100:
                raise ApiError('Maximum 100 PDF pages per upload.')
            pages = [(i + 1, page.extract_text() or '') for i, page in enumerate(reader.pages)]
        except ApiError:
            raise
        except Exception as exc:
            raise ApiError('Unable to read this PDF. Use a valid text-based PDF.') from exc
    else:
        raise ApiError('Upload a PDF, DOCX or UTF-8 TXT file.')
    chunks = []
    for page, text in pages:
        text = text.replace('\x00', '').strip()
        for start in range(0, len(text), 1800):
            chunk = text[start:start + 2000].strip()
            if chunk:
                chunks.append({'page': page, 'content': chunk, 'chunk_index': len(chunks)})
            if len(chunks) > 40:
                raise ApiError('Notes are too long. Split the file into smaller sections (maximum 40 chunks).')
            if start + 2000 >= len(text):
                break
    if not chunks or sum(len(c['content']) for c in chunks) < 80:
        raise ApiError('Not enough readable text. Scanned PDFs need OCR before upload.')
    return chunks
