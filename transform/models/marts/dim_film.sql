-- depends_on: {{ ref('int_quality_gate') }}
SELECT film_id AS film_key, title, release_date, is_blockbuster FROM {{ ref('stg_filme') }}
