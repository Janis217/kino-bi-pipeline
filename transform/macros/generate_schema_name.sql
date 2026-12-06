{#-
    Wie im Tutorial: ohne dieses Makro hängt dbt das custom schema an das Standard-Dataset an
    (staging_marts). Wir wollen genau die Datasets staging, intermediate und marts.
-#}
{% macro generate_schema_name(custom_schema_name, node) -%}
    {%- if custom_schema_name is none -%}
        {{ target.schema }}
    {%- else -%}
        {{ custom_schema_name | trim }}
    {%- endif -%}
{%- endmacro %}
