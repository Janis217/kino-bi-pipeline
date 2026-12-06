{#- Typumwandlung wie in Woche 11 (sql/10_staging.sql, Entscheid E-06). -#}

{#- Ganzzahl aus Text. "540.0" wird 540, "540.5" wird NULL und zählt als Umwandlungsfehler. -#}
{% macro to_int(col) -%}
    IF(MOD(SAFE_CAST(TRIM({{ col }}) AS NUMERIC), 1) = 0, CAST(SAFE_CAST(TRIM({{ col }}) AS NUMERIC) AS INT64), NULL)
{%- endmacro %}

{#- 1, wenn der Rohwert gefüllt ist, die Umwandlung aber leer ergibt; sonst 0. -#}
{% macro cast_error(raw_col, typed_expr) -%}
    IF({{ raw_col }} IS NOT NULL AND ({{ typed_expr }}) IS NULL, 1, 0)
{%- endmacro %}

{#- Datum als Schlüssel JJJJMMTT, wie im Sternschema. -#}
{% macro date_key(expr) -%}
    CAST(FORMAT_DATE('%Y%m%d', {{ expr }}) AS INT64)
{%- endmacro %}
