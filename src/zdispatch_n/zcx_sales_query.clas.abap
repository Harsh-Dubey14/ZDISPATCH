
CLASS zcx_sales_query DEFINITION
  PUBLIC
  INHERITING FROM cx_rap_query_provider
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    METHODS constructor
      IMPORTING
        previous LIKE previous OPTIONAL.

ENDCLASS.



CLASS ZCX_SALES_QUERY IMPLEMENTATION.


  METHOD constructor ##ADT_SUPPRESS_GENERATION.

    super->constructor(
      previous = previous
    ).

  ENDMETHOD.
ENDCLASS.
