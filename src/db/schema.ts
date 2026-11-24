// SQLite şeması (tasarım 6. bölüm, Dilim 1 kısmı). Postgres hedef şeması: docs/reference/schema.postgres.sql
import { sql } from 'drizzle-orm';
import { check, index, integer, sqliteTable, text, type AnySQLiteColumn } from 'drizzle-orm/sqlite-core';

const timestamp = (name: string) => integer(name, { mode: 'timestamp_ms' });

export const IDEA_STATUSES = ['pool', 'researching', 'go', 'no_go', 'parked'] as const;
export const DECISION_CATEGORIES = ['idea', 'product', 'scope', 'tech', 'tool', 'pricing', 'other'] as const;
export const DECISION_STATUSES = ['accepted', 'superseded'] as const;
export const EVENT_ACTORS = ['user', 'system', 'agent'] as const;
export const SUGGESTION_KINDS = ['research_brief', 'decision_draft', 'plan_patch'] as const;
export const SUGGESTION_STATUSES = ['pending', 'accepted', 'rejected', 'expired'] as const;

const inList = (values: readonly string[]) => sql.raw(values.map((v) => `'${v}'`).join(', '));

export const users = sqliteTable('users', {
  id: text('id').primaryKey(),
  name: text('name').notNull(),
  createdAt: timestamp('created_at').notNull(),
});

export const ideas = sqliteTable(
  'ideas',
  {
    id: text('id').primaryKey(),
    ownerId: text('owner_id').notNull().references(() => users.id),
    title: text('title').notNull(),
    pitch: text('pitch').notNull().default(''),
    importance: integer('importance').notNull(),
    status: text('status', { enum: IDEA_STATUSES }).notNull().default('pool'),
    revisitAt: timestamp('revisit_at'),
    projectId: text('project_id'),
    createdAt: timestamp('created_at').notNull(),
    pooledAt: timestamp('pooled_at').notNull(),
    researchStartedAt: timestamp('research_started_at'),
    decidedAt: timestamp('decided_at'),
  },
  (t) => [
    check('ideas_title_len', sql`length(trim(${t.title})) between 1 and 120`),
    check('ideas_importance', sql`${t.importance} between 1 and 3`),
    check('ideas_status', sql`${t.status} in (${inList(IDEA_STATUSES)})`),
    check('ideas_decided_at', sql`(${t.status} in ('go', 'no_go', 'parked')) = (${t.decidedAt} is not null)`),
    check('ideas_research_started', sql`${t.status} <> 'researching' or ${t.researchStartedAt} is not null`),
    index('ideas_owner_status_idx').on(t.ownerId, t.status),
  ],
);

export const decisions = sqliteTable(
  'decisions',
  {
    id: text('id').primaryKey(),
    ownerId: text('owner_id').notNull().references(() => users.id),
    ideaId: text('idea_id').references(() => ideas.id),
    projectId: text('project_id'),
    category: text('category', { enum: DECISION_CATEGORIES }).notNull(),
    question: text('question').notNull(),
    choice: text('choice').notNull(),
    rationale: text('rationale').notNull(),
    alternatives: text('alternatives').notNull().default('[]'),
    status: text('status', { enum: DECISION_STATUSES }).notNull().default('accepted'),
    supersededBy: text('superseded_by').references((): AnySQLiteColumn => decisions.id),
    decidedAt: timestamp('decided_at').notNull(),
  },
  (t) => [
    check('decisions_category', sql`${t.category} in (${inList(DECISION_CATEGORIES)})`),
    check('decisions_status', sql`${t.status} in (${inList(DECISION_STATUSES)})`),
    check('decisions_rationale', sql`length(trim(${t.rationale})) > 0`),
    check('decisions_superseded', sql`(${t.status} = 'superseded') = (${t.supersededBy} is not null)`),
    check('decisions_target', sql`${t.ideaId} is not null or ${t.projectId} is not null`),
    index('decisions_owner_idea_idx').on(t.ownerId, t.ideaId),
  ],
);

export const events = sqliteTable(
  'events',
  {
    id: integer('id').primaryKey({ autoIncrement: true }),
    ownerId: text('owner_id').notNull().references(() => users.id),
    ideaId: text('idea_id'),
    projectId: text('project_id'),
    actor: text('actor', { enum: EVENT_ACTORS }).notNull(),
    type: text('type').notNull(),
    payload: text('payload').notNull().default('{}'),
    createdAt: timestamp('created_at').notNull(),
  },
  (t) => [
    check('events_actor', sql`${t.actor} in (${inList(EVENT_ACTORS)})`),
    index('events_owner_created_idx').on(t.ownerId, t.createdAt),
  ],
);

/** Ajan ve AI çıktısının tek kapısı (tasarım 14. bölüm). Kabul edilene kadar hiçbir duruma dokunmaz. */
export const suggestions = sqliteTable(
  'suggestions',
  {
    id: text('id').primaryKey(),
    ownerId: text('owner_id').notNull().references(() => users.id),
    ideaId: text('idea_id').references(() => ideas.id),
    projectId: text('project_id'),
    kind: text('kind', { enum: SUGGESTION_KINDS }).notNull(),
    payload: text('payload').notNull(),
    status: text('status', { enum: SUGGESTION_STATUSES }).notNull().default('pending'),
    source: text('source').notNull(),
    createdAt: timestamp('created_at').notNull(),
    resolvedAt: timestamp('resolved_at'),
  },
  (t) => [
    check('suggestions_kind', sql`${t.kind} in (${inList(SUGGESTION_KINDS)})`),
    check('suggestions_status', sql`${t.status} in (${inList(SUGGESTION_STATUSES)})`),
    check('suggestions_source', sql`length(trim(${t.source})) > 0`),
    check('suggestions_resolved', sql`(${t.status} = 'pending') = (${t.resolvedAt} is null)`),
    check('suggestions_target', sql`(${t.ideaId} is not null) + (${t.projectId} is not null) = 1`),
    index('suggestions_owner_idea_status_idx').on(t.ownerId, t.ideaId, t.status),
  ],
);
