CREATE TABLE `suggestions` (
	`id` text PRIMARY KEY NOT NULL,
	`owner_id` text NOT NULL,
	`idea_id` text,
	`project_id` text,
	`kind` text NOT NULL,
	`payload` text NOT NULL,
	`status` text DEFAULT 'pending' NOT NULL,
	`source` text NOT NULL,
	`created_at` integer NOT NULL,
	`resolved_at` integer,
	FOREIGN KEY (`owner_id`) REFERENCES `users`(`id`) ON UPDATE no action ON DELETE no action,
	FOREIGN KEY (`idea_id`) REFERENCES `ideas`(`id`) ON UPDATE no action ON DELETE no action,
	CONSTRAINT "suggestions_kind" CHECK("suggestions"."kind" in ('research_brief', 'decision_draft', 'plan_patch')),
	CONSTRAINT "suggestions_status" CHECK("suggestions"."status" in ('pending', 'accepted', 'rejected', 'expired')),
	CONSTRAINT "suggestions_source" CHECK(length(trim("suggestions"."source")) > 0),
	CONSTRAINT "suggestions_resolved" CHECK(("suggestions"."status" = 'pending') = ("suggestions"."resolved_at" is null)),
	CONSTRAINT "suggestions_target" CHECK(("suggestions"."idea_id" is not null) + ("suggestions"."project_id" is not null) = 1)
);
--> statement-breakpoint
CREATE INDEX `suggestions_owner_idea_status_idx` ON `suggestions` (`owner_id`,`idea_id`,`status`);