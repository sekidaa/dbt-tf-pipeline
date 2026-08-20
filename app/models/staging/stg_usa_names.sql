{{
    config(
        materialized='view'
    )
}}

with source as (

    select * from {{ source('usa_names', 'usa_1910_current') }}

),

renamed as (

    select
        cast(year as int64)             as birth_year,
        upper(trim(state))              as state_code,
        case gender
            when 'M' then 'male'
            when 'F' then 'female'
            else 'unknown'
        end                             as gender,
        initcap(trim(name))             as given_name,
        cast(number as int64)           as birth_count
    from source
    where year is not null
      and name is not null
      and number > 0

)

select * from renamed
