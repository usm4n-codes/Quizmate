from io import BytesIO
from pypdf import PdfReader
from errors import ApiError


def extract_chunks(data, filename):
    if filename.lower().endswith('.txt'):
        try:
            pages = [(1, data.decode('utf-8-sig'))]
        except UnicodeDecodeError as exc:
            raise ApiError('TXT files must use UTF-8 encoding.') from exc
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
        raise ApiError('Upload a PDF or UTF-8 TXT file.')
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
