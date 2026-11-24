// fos: ajanın uygulamaya tek kapısı. Yalnızca okuma ve öneri gönderme vardır (K7):
// karar verme, araştırmaya alma, adım kapatma ve kural aşma komutu yoktur.
import type { Db } from '@/db/client';
import { AGENT_UNKNOWN, briefService } from '@/services/briefs';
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
  // Araştırmadaki fikirde yalnızca bu turun dosyası güncel sayılır (K3 ile aynı kapsam).
  const latest = briefs.latestForIdea(idea.id, idea.status === 'researching' ? idea.researchStartedAt : null);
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
  // fos'tan gelen her dosya ajan çıktısıdır: kaynak her zaman agent: önekini taşır (olay aktörü agent olur).
  const given = sourceAt >= 0 ? (flags[sourceAt + 1] ?? '').trim() : '';
  const source = !given ? AGENT_UNKNOWN : given.startsWith('agent:') ? given : `agent:${given}`;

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
    // Windows PowerShell 5.1 UTF-8 dosyaları BOM ile yazar.
    json = JSON.parse(text.replace(/^﻿/, ''));
  } catch {
    io.err(cli.invalidJson);
    return 1;
  }

  const result = briefService(deps.db, deps.userId, deps.now).submit(json, source);
  if (!result.ok) {
    for (const issue of result.issues) io.err(`${issue.path || cli.rootPath}: ${issue.message}`);
    return 1;
  }
  io.out(cli.submitted(result.suggestionId));
  return 0;
}
