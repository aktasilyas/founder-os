// fos: ajanın uygulamaya tek kapısı. Yalnızca okuma ve öneri gönderme vardır (K7):
// karar verme, araştırmaya alma, adım kapatma ve kural aşma komutu yoktur.
import type { Db } from '@/db/client';
import { briefService } from '@/services/briefs';
import { ideaService, type IdeaRow } from '@/services/ideas';
import { cli } from '@/ui/messages.tr';

export interface CliIo {
  out(line: string): void;
  err(line: string): void;
  readFile(path: string): string;
}

type Deps = { db: Db; userId: string; now?: () => Date };

const MAX_BYTES = 1_048_576;

export function runCli(argv: string[], io: CliIo, deps: Deps): number {
  const [group, command, ...rest] = argv;
  if (group === 'idea' && command === 'list') return ideaList(io, deps);
  if (group === 'idea' && command === 'show' && rest[0]) return ideaShow(rest[0], io, deps);
  if (group === 'research' && command === 'submit' && rest[0]) return researchSubmit(rest, io, deps);
  io.err(cli.unknownCommand);
  for (const line of cli.usage) io.err(line);
  return 2;
}

const allIdeas = (deps: Deps): IdeaRow[] => {
  const { researching, pool, decided } = ideaService(deps.db, deps.userId, deps.now).list();
  return [...researching, ...pool, ...decided];
};

function ideaList(io: CliIo, deps: Deps): number {
  for (const i of allIdeas(deps)) io.out(`${i.id}  ${i.status}  ${i.importance}  ${i.title}`);
  return 0;
}

function ideaShow(id: string, io: CliIo, deps: Deps): number {
  const idea = allIdeas(deps).find((i) => i.id === id);
  if (!idea) {
    io.err(cli.ideaNotFound);
    return 1;
  }
  io.out(`# ${idea.title}`);
  io.out('');
  io.out(cli.status(idea.status));
  io.out(cli.importance(idea.importance));
  if (idea.pitch) {
    io.out('');
    io.out(idea.pitch);
  }
  const briefs = briefService(deps.db, deps.userId, deps.now);
  const latest = briefs.latestForIdea(idea.id);
  if (latest) {
    io.out('');
    io.out(cli.latestBrief(latest.status));
    const reason = briefs.rejectReason(latest.id);
    if (reason) io.out(cli.rejectReason(reason));
  }
  return 0;
}

function researchSubmit(args: string[], io: CliIo, deps: Deps): number {
  const [path, ...flags] = args;
  const sourceAt = flags.indexOf('--source');
  const source = sourceAt >= 0 ? (flags[sourceAt + 1] ?? '') : 'agent:unknown';

  let text: string;
  try {
    text = io.readFile(path);
  } catch {
    io.err(cli.fileUnreadable(path));
    return 1;
  }
  if (Buffer.byteLength(text, 'utf8') > MAX_BYTES) {
    io.err(cli.fileTooLarge);
    return 1;
  }
  let json: unknown;
  try {
    json = JSON.parse(text);
  } catch {
    io.err(cli.invalidJson);
    return 1;
  }

  const result = briefService(deps.db, deps.userId, deps.now).submit(json, source);
  if (!result.ok) {
    for (const issue of result.issues) io.err(`${issue.path || '(kök)'}: ${issue.message}`);
    return 1;
  }
  io.out(cli.submitted(result.suggestionId));
  return 0;
}
