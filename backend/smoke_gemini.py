"""Manual provider smoke test using synthetic notes; no database writes."""
import os
from pathlib import Path

from dotenv import load_dotenv

from errors import ApiError
from services import Gemini


def main():
    load_dotenv(Path(__file__).with_name('.env'))
    ai = Gemini({name: os.getenv(name, '') for name in
        ('GEMINI_API_KEY', 'GEMINI_GENERATION_MODEL', 'GEMINI_EMBEDDING_MODEL')})
    try:
        vectors = ai.embed(['Mitosis produces two genetically identical daughter cells.'], 'RETRIEVAL_QUERY')
        print(f'Embedding: OK ({len(vectors[0])} dimensions)', flush=True)
        questions = ai.generate('Mitosis', 3, [{'id': 'synthetic-source', 'filename': 'synthetic.txt',
            'page': 1, 'text': 'Mitosis produces two genetically identical daughter cells. '
            'During prophase chromosomes condense. During metaphase chromosomes align at the middle '
            'of the cell. During anaphase sister chromatids separate to opposite poles. '
            'During telophase two new nuclear envelopes form.'}])
        print(f'Generation: OK ({len(questions)} validated questions)', flush=True)
    except ApiError as exc:
        print(f'Provider smoke test: HTTP {exc.status}: {exc}', flush=True)
        raise SystemExit(1)


if __name__ == '__main__':
    main()
