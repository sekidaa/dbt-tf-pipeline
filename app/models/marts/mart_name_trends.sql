{{
    config(
        materialized='table',
        partition_by={
            'field': 'birth_year',
            'data_type': 'int64',
            'range': {
                'start': 1910,
                'end': 2030,
                'interval': 10
            }
        },
        cluster_by=['state_code', 'gender']
    )
}}

with staged as (

    select * from {{ ref('stg_usa_names') }}

),

aggregated as (

    select
        birth_year,
        state_code,
        gender,
        given_name,
        sum(birth_count) as birth_count
    from staged
    group by 1, 2, 3, 4

),

ranked as (

    select
        *,
        row_number() over (
            partition by birth_year, state_code, gender
            order by birth_count desc, given_name asc
        ) as rank_in_state
    from aggregated

)

select * from ranked
where rank_in_state <= 10
