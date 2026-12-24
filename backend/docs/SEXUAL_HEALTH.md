# Sexual Health module

Backend module for sexual health check-ins, contraception, pregnancy concern,
pain, symptoms, consent and safety, sexual desire, emotional comfort,
screening, preferences and AI context.

All sensitive fields are optional. The module never requires a user to answer a
sensitive question. Missing values are stored as `null`.

## Database migration

Run the SQL file in the Supabase SQL Editor:

1. Open the Supabase dashboard for this project.
2. Open **SQL Editor**.
3. Paste the contents of `backend/sql/create_sexual_health.sql`
   (same file as `supabase/migrations/202612230002_create_sexual_health.sql`).
4. Run it. The script is safe to run more than once.
5. Restart the backend.

The script creates:

- `public.sexual_health_checkins` (UUID primary key, user foreign key,
  indexes, enum checks, rating checks, row-level security).
- `public.sexual_health_preferences` (one row per user, AI consent settings,
  row-level security).

## Endpoints

Base path: `/api/sexual-health`. All routes need `Authorization: Bearer <token>`.
The user id comes from the token only. A record that belongs to another user
returns `404`.

| Method | Path | Purpose |
| --- | --- | --- |
| POST | `/check-ins` | Create a check-in. Multiple check-ins per date are allowed. |
| PATCH | `/check-ins/:id` | Partial update. Send `null` to clear a field. |
| DELETE | `/check-ins/:id` | Delete a check-in. |
| GET | `/check-ins` | List check-ins, newest first, with pagination and filters. |
| GET | `/check-ins/:id` | Get one check-in. |
| GET | `/check-ins/history` | Full history, newest first, with date filters. |
| GET | `/check-ins/summary` | Summary numbers with sample sizes. |
| GET | `/check-ins/today` | Today's check-ins. Optional `timezone`. |
| GET | `/check-ins/patterns` | Pattern analytics, estimated cycle phases and associations. |
| GET | `/preferences` | Read preferences (defaults when no row exists). |
| PATCH | `/preferences` | Update pregnancy intention and AI consent settings. |

Static routes are declared before `/:id`.

Query parameters for list, history, summary and patterns:

- `page` (default 1), `limit` (default 20, max 100)
- `startDate`, `endDate` (`YYYY-MM-DD`, start must be before end)
- `activityOccurred` (`true` / `false`)
- `hasSymptoms` (`true` / `false`)
- `pregnancyConcern` (`true` / `false`)
- `consentStatus` (`consensual`, `non_consensual`, `unsure`, `prefer_not_to_say`)

## Validation and privacy

- UUID path parameters are checked with `ParseUUIDPipe`.
- Dates must be valid calendar dates.
- Enum values are checked against the allowed lists.
- Ratings are 1 to 10. Durations are 0 or more.
- Arrays are unique and limited to 10 items.
- `privateNotes` and `safetyNotes` are limited to 5000 and 2000 characters.
- A `userId` field in the body is rejected by the global validation pipe.
- Every query is scoped to the authenticated user. Row-level security is on.
- Service role credentials stay on the backend. Health records are not logged.

## AI integration

`SexualHealthContextService.getSexualHealthContext(userId, options)` returns
structured context for the assistant:

```ts
const context = await contextService.getSexualHealthContext(userId, {
  days: 30,
  concern: 'pregnancy_concern',
});
```

Behavior:

- Returns `personalizationEnabled: false` and no health data when the user
  did not enable AI personalization.
- Reads only the last N days. N is capped by `aiContextWindowDays`.
- Excludes `privateNotes` and `safetyNotes` unless the user set
  `aiIncludePrivateNotes` and the caller passes `includePrivateNotes: true`.
- Returns `null` for missing values. Adds `dataAvailability` and
  `observationCounts`.
- Uses estimated cycle phase only. It does not treat a predicted phase as
  confirmed ovulation.
- Never calls an external AI provider.

`SexualHealthQuestioningService.getNextQuestion(userId, concern, options)`
returns exactly one question at a time:

- Concerns: `pregnancy_concern`, `protection_failure`,
  `sexual_health_symptoms`, `pain_or_discomfort`, `change_in_desire`,
  `emotional_concern`, `sti_screening_concern`, `consent_and_safety`.
- Skips fields that are already known. `skipFields` lets the user skip
  sensitive questions.
- Stops routine questions and returns an urgent-care message for severe pain
  or severe symptoms (8 or more out of 10).
- Gives a supportive, nonjudgmental message for a non-consensual report or a
  safety concern.
- Does not diagnose and does not calculate definitive pregnancy risk.

To connect the assistant, inject `SexualHealthQuestioningService` where the
chat flow selects its next question, and use the returned `question`,
`sensitive`, `urgent` and `stopRoutineQuestions` fields. Ask the user before
saving any new sensitive answer.

## Postman examples

1. Set collection variables: `baseUrl` = `http://localhost:3000`,
   `token` = a Supabase access token from the app session.
2. Add header `Authorization: Bearer {{token}}` to all requests.

Create a minimal check-in:

```http
POST {{baseUrl}}/api/sexual-health/check-ins
Content-Type: application/json

{ "date": "2026-12-23" }
```

Create a complete check-in:

```http
POST {{baseUrl}}/api/sexual-health/check-ins
Content-Type: application/json

{
  "date": "2026-12-23",
  "activityOccurred": true,
  "protectionUsed": true,
  "protectionMethods": ["condom"],
  "contraceptionMethods": ["birth_control_pill"],
  "protectionFailure": false,
  "pregnancyConcern": false,
  "painExperienced": false,
  "desireLevel": 6,
  "desireChange": "unchanged",
  "emotionalComfort": 8,
  "emotions": ["safe"],
  "consentStatus": "consensual",
  "safetyConcern": false
}
```

Update and clear a field:

```http
PATCH {{baseUrl}}/api/sexual-health/check-ins/{{id}}
Content-Type: application/json

{ "desireLevel": 8, "painLocation": null }
```

Enable AI personalization:

```http
PATCH {{baseUrl}}/api/sexual-health/preferences
Content-Type: application/json

{
  "aiPersonalizationEnabled": true,
  "aiContextWindowDays": 30
}
```

Read the summary:

```http
GET {{baseUrl}}/api/sexual-health/check-ins/summary?startDate=2026-01-01&endDate=2026-12-31
```

Swagger UI: `http://localhost:8091` (or `http://localhost:3000/api/docs`)
lists every schema, optional field, validation rule and error response.

## Tests

Run from `backend`:

```bash
npm test
```

The suite covers minimal and complete creation, updates, deletes, history,
pagination and filters, invalid ratings and enums, unauthorized and cross-user
access, AI consent, private note exclusion, missing data, summary calculations,
missing cycle data, question selection and urgent symptom handling.

## Remaining optional features

- Private sexual health journal.
- Advanced relationship reflections and statistical correlations.
- Personalized reminders and advanced contraceptive reminders.
- Long-term pattern comparisons.
