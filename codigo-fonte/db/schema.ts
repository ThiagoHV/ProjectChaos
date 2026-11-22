import { sqliteTable, text, integer } from 'drizzle-orm/sqlite-core';
export const saves = sqliteTable('player_saves', {userId:text('user_id').primaryKey(),payload:text('payload').notNull(),revision:integer('revision').notNull(),updatedAt:text('updated_at').notNull(),operationId:text('operation_id'),previousPayload:text('previous_payload')});
