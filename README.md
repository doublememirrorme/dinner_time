# Dinner Time
Dinner time finds recipes you can cook with the ingredients you have at home!

## How it works
- The Allrecipes dataset is imported into a relational model:
  - `recipes`
  - `ingredients` (normalized, unique)
  - `recipe_ingredients` (join table; stores the original `raw_text` line for display)
- Ingredient lines like `"1 cup all-purpose flour"` are normalized during import so user pantry ingredients match the same canonical tokens.
- Recipe relevance is computed by ingredient overlap (more matched ingredients = higher rank).

## Setup (local)

### Requirements
- Ruby 3.4.8
- Rails 8.1.2
- PostgreSQL (tested with Postgres 18)

### Install
```bash
bundle install
bin/rails db:create db:migrate
```

### Import dataset
Download and unzip:
```bash
wget <DATASET_URL>
gzip -dc recipes-en.json.gz > recipes-en.json
```

Import into the database:
```bash
bin/rails 'import:recipes[recipes-en.json]'
```

## Run
```bash
bin/rails server
```

