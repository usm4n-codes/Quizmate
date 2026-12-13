-- Extend the existing private bucket without changing access policies.
update storage.buckets
set allowed_mime_types = array[
  'application/pdf',
  'text/plain',
  'application/vnd.openxmlformats-officedocument.wordprocessingml.document'
]
where id = 'quizmate-notes';
