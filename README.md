# Dinner Time
Dinner Time finds recipes you can cook with the ingredients you have at home.

**Live demo:** https://dinner-time-ln0c.onrender.com/

## User Stories
- As a user, I can enter the ingredients I have at home so that the app can find recipes I can cook right now.
- As a user, I can check recipes ingredient list so that I can confirm I have what I need before cooking.

## How it works
- Dataset is imported into a relational model:
  - `recipes` - recipe metadata (title, cook time, ratings, etc.)
  - `recipe_ingredients` - stores `raw_text` (original line) and `parsed_name` (extracted ingredient name)
- Ingredient lines like `"1 cup all-purpose flour"` are parsed using [Ingreedy](https://github.com/iancanderson/ingreedy) to extract the ingredient name (`"all-purpose flour"`)
- Full-text search with PostgreSQL `tsvector` enables stemming (e.g., "tomato" matches "tomatoes")
- Trigram indexes (`pg_trgm`) support fuzzy matching for typos

### Ranking algorithm
Recipes are ranked by:
1. **Can make** - recipes where users have all ingredients appear first
2. **Missing count** - fewer missing ingredients ranks higher
3. **Matched count** - more matched ingredients as tie-breaker
4. **Ratings** - higher rated recipes win final ties

## Setup (local)

### Requirements
- Ruby 3.4
- Rails 8.1
- PostgreSQL 15+ (requires `pg_trgm` extension)

### Install
```bash
bundle install
bin/rails db:create db:migrate
```

### Import dataset into DB
```bash
bin/rails import:recipes[recipes-en.json]
```

If using zsh use:
```bash
bin/rails 'import:recipes[recipes-en.json]'
```

To reset and reimport:
```bash
bin/rails db:reset && bin/rails import:recipes[recipes-en.json]
```

## Run
```bash
bin/dev
```

Open http://localhost:3000 and start adding pantry items!

## Deploy (Render)
This app is configured for deployment on [Render](https://render.com) using the `render.yaml` blueprint.

### Quick Deploy
1. Create a new **Blueprint** on Render and connect your fork
2. Render will automatically create:
   - A web service
   - A PostgreSQL database
3. Set the `RAILS_MASTER_KEY` environment variable (from `config/master.key`)

### Import Recipes (Post-Deploy)
Since Render's free tier doesn't support shell access, use the admin API endpoint to import recipes into DB:
```bash
curl -X POST https://your-app.onrender.com/admin/import_recipes \
  -H "X-Admin-Token: YOUR_ADMIN_TOKEN"
```

Get your `ADMIN_TOKEN` from Render Dashboard → Environment → `ADMIN_TOKEN`.

Importing takes a while to finish so grab a coffee.

### Environment Variables

| Variable | Description |
|----------|-------------|
| `DATABASE_URL` | Auto-set by Render from the linked database |
| `RAILS_MASTER_KEY` | Contents of `config/master.key` (required) |
| `RAILS_ENV` | Set to `production` |
| `PORT` | Set to `10000` for Render's port scanning |
| `ADMIN_TOKEN` | Auto-generated, used when authenticating dataset import |

