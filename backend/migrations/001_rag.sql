-- Run once in the existing project's Supabase SQL editor.
begin;
create extension if not exists vector with schema extensions;
create table public.qm_subjects (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 name text not null check(length(name) between 1 and 80), created_at timestamptz not null default now(), unique(id,user_id)
);
create table public.qm_documents (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 subject_id uuid not null, filename text not null, storage_path text not null,
 status text not null check(status in ('processing','ready','failed')), chunk_count integer not null default 0,
 embedding_model text not null, error text, created_at timestamptz not null default now(), unique(id,user_id,subject_id),
 foreign key(subject_id,user_id) references public.qm_subjects(id,user_id) on delete cascade
);
create table public.qm_chunks (
 id uuid primary key default gen_random_uuid(), user_id uuid not null, subject_id uuid not null, document_id uuid not null,
 chunk_index integer not null, page integer not null check(page > 0), content text not null, embedding extensions.vector(768) not null,
 unique(document_id,chunk_index), foreign key(document_id,user_id,subject_id) references public.qm_documents(id,user_id,subject_id) on delete cascade
);
create table public.qm_quizzes (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 subject_id uuid not null, title text not null, questions jsonb not null check(jsonb_typeof(questions)='array'),
 sources jsonb not null check(jsonb_typeof(sources)='array'), created_at timestamptz not null default now(), unique(id,user_id),
 foreign key(subject_id,user_id) references public.qm_subjects(id,user_id) on delete cascade
);
create table public.qm_attempts (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 quiz_id uuid not null, answers jsonb not null, score integer not null, total integer not null check(total between 1 and 10),
 created_at timestamptz not null default now(), check(score between 0 and total),
 foreign key(quiz_id,user_id) references public.qm_quizzes(id,user_id) on delete cascade
);
create index on public.qm_subjects(user_id,created_at desc);
create index on public.qm_documents(user_id,subject_id);
create index on public.qm_chunks(user_id,subject_id);
create index on public.qm_quizzes(user_id,subject_id);
create index on public.qm_attempts(user_id,created_at desc);
alter table public.qm_subjects enable row level security;
alter table public.qm_documents enable row level security;
alter table public.qm_chunks enable row level security;
alter table public.qm_quizzes enable row level security;
alter table public.qm_attempts enable row level security;
-- All data access goes through the backend, which verifies identity and ownership.
revoke all on public.qm_subjects,public.qm_documents,public.qm_chunks,public.qm_quizzes,public.qm_attempts from anon,authenticated;
grant all on public.qm_subjects,public.qm_documents,public.qm_chunks,public.qm_quizzes,public.qm_attempts to service_role;
create function public.qm_match_chunks(p_user_id uuid,p_subject_id uuid,query_embedding extensions.vector(768),p_model text,match_count integer default 8)
returns table(id uuid,filename text,page integer,content text,similarity double precision)
language sql stable security invoker set search_path=public,extensions as $$
 select c.id,d.filename,c.page,c.content,1-(c.embedding <=> query_embedding)
 from public.qm_chunks c join public.qm_documents d on d.id=c.document_id and d.user_id=c.user_id
 where c.user_id=p_user_id and c.subject_id=p_subject_id and d.status='ready' and d.embedding_model=p_model
 and 1-(c.embedding <=> query_embedding)>=0.25
 order by c.embedding <=> query_embedding limit least(greatest(match_count,1),12);
$$;
revoke all on function public.qm_match_chunks(uuid,uuid,extensions.vector,text,integer) from public,anon,authenticated;
grant execute on function public.qm_match_chunks(uuid,uuid,extensions.vector,text,integer) to service_role;
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('quizmate-notes','quizmate-notes',false,5242880,array['application/pdf','text/plain']) on conflict(id) do nothing;
notify pgrst,'reload schema';
commit;
