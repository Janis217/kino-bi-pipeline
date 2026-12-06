{#-
    Gibt die neueste Lieferung in raw als Datumsliteral zurück, zum Beispiel DATE '2026-11-02'.
    Wie latest_version im Tutorial: raw hält mehrere Lieferungen nebeneinander, eine pro Partition.
    Die Version wird beim Kompilieren abgefragt und als fester Wert ins SQL geschrieben, damit
    BigQuery nur diese eine Partition liest. Massgebend ist die Kasse, die wichtigste Quelle.
-#}
{% macro latest_version() %}
    {%- set pos = source('raw', 'kiosk_pos_positionen') -%}
    {%- if execute -%}
        {%- set result = run_query("SELECT CAST(MAX(_PARTITIONDATE) AS STRING) FROM " ~ pos) -%}
        {%- set version = result.columns[0].values()[0] -%}
        {%- if version is none -%}
            {{ exceptions.raise_compiler_error("raw.kiosk_pos_positionen hat keine Partition, es gibt keine Lieferung") }}
        {%- endif -%}
        DATE '{{ version }}'
    {%- else -%}
        DATE '1970-01-01'
    {%- endif -%}
{% endmacro %}
