CREATE TABLE `decisions` (
	`id` text PRIMARY KEY NOT NULL,
	`owner_id` text NOT NULL,
	`idea_id` text,
	`project_id` text,
	`category` text NOT NULL,
	`question` text NOT NULL,
	`choice` text NOT NULL,
	`rationale` text NOT NULL,
	`alternatives` text DEFAULT '[]' NOT NULL,
	`status` text DEFAULT 'accepted' NOT NULL,
	`superseded_by` text,
	`decided_at` integer NOT NULL,
	FOREIGN KEY (`owner_id`) REFERENCES `users`(`id`) ON UPDATE no action ON DELETE no action,
	FOREIGN KEY (`idea_id`) REFERENCES `ideas`(`id`) ON UPDATE no action ON DELETE no action,
	FOREIGN KEY (`superseded_by`) REFERENCES `decisions`(`id`) ON UPDATE no action ON DELETE no action,
	CONSTRAINT "decisions_category" CHECK("decisions"."category" in ('idea', 'product', 'scope', 'tech', 'tool', 'pricing', 'other')),
	CONSTRAINT "decisions_status" CHECK("decisions"."status" in ('accepted', 'superseded')),
	CONSTRAINT "decisions_rationale" CHECK(length(trim("decisions"."rationale")) > 0),
	CONSTRAINT "decisions_superseded" CHECK(("decisions"."status" = 'superseded') = ("decisions"."superseded_by" is not null)),
	CONSTRAINT "decisions_target" CHECK("decisions"."idea_id" is not null or "decisions"."project_id" is not null)
);
--> statement-breakpoint
CREATE INDEX `decisions_owner_idea_idx` ON `decisions` (`owner_id`,`idea_id`);--> statement-breakpoint
CREATE TABLE `events` (
	`id` integer PRIMARY KEY AUTOINCREMENT NOT NULL,
	`owner_id` text NOT NULL,
	`idea_id` text,
	`project_id` text,
	`actor` text NOT NULL,
	`type` text NOT NULL,
	`payload` text DEFAULT '{}' NOT NULL,
	`created_at` integer NOT NULL,
	FOREIGN KEY (`owner_id`) REFERENCES `users`(`id`) ON UPDATE no action ON DELETE no action,
	CONSTRAINT "events_actor" CHECK("events"."actor" in ('user', 'system', 'agent'))
);
--> statement-breakpoint
CREATE INDEX `events_owner_created_idx` ON `events` (`owner_id`,`created_at`);--> statement-breakpoint
CREATE TABLE `ideas` (
	`id` text PRIMARY KEY NOT NULL,
	`owner_id` text NOT NULL,
	`title` text NOT NULL,
	`pitch` text DEFAULT '' NOT NULL,
	`importance` integer NOT NULL,
	`status` text DEFAULT 'pool' NOT NULL,
	`revisit_at` integer,
	`project_id` text,
	`created_at` integer NOT NULL,
	`pooled_at` integer NOT NULL,
	`research_started_at` integer,
	`decided_at` integer,
	FOREIGN KEY (`owner_id`) REFERENCES `users`(`id`) ON UPDATE no action ON DELETE no action,
	CONSTRAINT "ideas_title_len" CHECK(length(trim("ideas"."title")) between 1 and 120),
	CONSTRAINT "ideas_importance" CHECK("ideas"."importance" between 1 and 3),
	CONSTRAINT "ideas_status" CHECK("ideas"."status" in ('pool', 'researching', 'go', 'no_go', 'parked')),
	CONSTRAINT "ideas_decided_at" CHECK(("ideas"."status" in ('go', 'no_go', 'parked')) = ("ideas"."decided_at" is not null)),
	CONSTRAINT "ideas_research_started" CHECK("ideas"."status" <> 'researching' or "ideas"."research_started_at" is not null)
);
--> statement-breakpoint
CREATE INDEX `ideas_owner_status_idx` ON `ideas` (`owner_id`,`status`);--> statement-breakpoint
CREATE TABLE `users` (
	`id` text PRIMARY KEY NOT NULL,
	`name` text NOT NULL,
	`created_at` integer NOT NULL
);
