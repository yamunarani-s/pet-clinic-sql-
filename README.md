# Pet Clinic Database (SQL)

A relational database for a small veterinary clinic, written in SQL and tested on SQLite. It keeps track of owners, pets, vets, visits, billed services and vaccinations, and includes queries a front desk would actually use.

## What's inside

| Table | Purpose |
|---|---|
| owners | Contact details |
| pets | Animals, linked to an owner |
| vets | Staff and specialty |
| services | Price list |
| visits | One row per appointment |
| visit_services | Services billed per visit |
| vaccinations | Shots given and next due date |

There is also a view, `v_visit_bills`, that totals the bill for each visit.

## Queries included

- Pets with their owners and ages
- Overdue vaccinations
- Revenue per vet
- Most used services
- Total spent per owner
- Pets with no visit in 90+ days
- Visit history numbered per pet (window function)

## How to run

```
sqlite3 clinic.db < pet_clinic.sql
```

Or paste the contents of `pet_clinic.sql` into any SQLite online editor.

## Skills shown

Table design and normalization, primary and foreign keys, CHECK and UNIQUE constraints, indexes, joins, subqueries, aggregation, views and window functions.
