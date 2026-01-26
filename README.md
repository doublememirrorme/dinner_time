# Dinner Time
Dinner Time finds recipes you can cook with the ingredients you have at home.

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
bin/rails server
```

Open http://localhost:3000 and start adding pantry items!

