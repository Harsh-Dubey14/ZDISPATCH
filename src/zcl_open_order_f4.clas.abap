CLASS zcl_open_order_f4 DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_rap_query_provider.

  PRIVATE SECTION.
    CLASS-METHODS page_customer
      IMPORTING io_request TYPE REF TO if_rap_query_request
      CHANGING  ct_data    TYPE STANDARD TABLE.

    CLASS-METHODS page_so
      IMPORTING io_request TYPE REF TO if_rap_query_request
      CHANGING  ct_data    TYPE STANDARD TABLE.

    CLASS-METHODS page_item
      IMPORTING io_request TYPE REF TO if_rap_query_request
      CHANGING  ct_data    TYPE STANDARD TABLE.
ENDCLASS.



CLASS ZCL_OPEN_ORDER_F4 IMPLEMENTATION.


  METHOD if_rap_query_provider~select.

    DATA lv_entity_id      TYPE string.
    DATA lv_customer       TYPE kunnr.
    DATA lv_cname          TYPE name1_gp.
    DATA lv_sales_order    TYPE vbeln_va.
    DATA lv_customer_total TYPE int8.
    DATA lv_so_total       TYPE int8.
    DATA lv_item_total     TYPE int8.

    DATA lt_customer TYPE STANDARD TABLE OF zce_open_so_customer_f4.
    DATA lt_so       TYPE STANDARD TABLE OF zce_open_so_f4.
    DATA lt_item     TYPE STANDARD TABLE OF zce_open_so_item_f4.

    lv_entity_id = io_request->get_entity_id( ).

    TRY.

        DATA(lt_filter) = io_request->get_filter( )->get_as_ranges( ).

        LOOP AT lt_filter INTO DATA(ls_filter).
          CASE to_upper( ls_filter-name ).

            WHEN 'CUSTOMER'.
              IF ls_filter-range IS NOT INITIAL.
                lv_customer = ls_filter-range[ 1 ]-low.
                CONDENSE lv_customer NO-GAPS.
              ENDIF.

            WHEN 'CUSTOMERNAME'.
               IF ls_filter-range IS NOT INITIAL.
                lv_cname = ls_filter-range[ 1 ]-low.
                CONDENSE lv_customer NO-GAPS.
              ENDIF.

            WHEN 'SALESORDER'.
              IF ls_filter-range IS NOT INITIAL.
                lv_sales_order = ls_filter-range[ 1 ]-low.
                CONDENSE lv_sales_order NO-GAPS.

                IF strlen( lv_sales_order ) < 10.
                  lv_sales_order = |{ lv_sales_order WIDTH = 10 ALIGN = RIGHT PAD = '0' }|.
                ENDIF.
              ENDIF.

          ENDCASE.
        ENDLOOP.


        CASE to_upper( lv_entity_id ).

          WHEN 'ZCE_OPEN_SO_CUSTOMER_F4'.

            SELECT DISTINCT
                   so~SoldToParty AS Customer,
                   cu~CustomerName AS CustomerName
              FROM I_SalesDocument wiTH PRIVILEGED ACCESS AS so
              LEFT OUTER JOIN I_Customer wiTH PRIVILEGED ACCESS AS cu
                ON cu~Customer = so~SoldToParty
              WHERE so~SoldToParty <> ''
              INTO CORRESPONDING FIELDS OF TABLE @lt_customer.
            IF lv_customer IS NOT INITIAL.
            delete lt_customer WHERE Customer <> lv_customer.
            ENDIF.
            if lv_cname is NOT INITIAL.
             delete lt_customer WHERE CustomerName <>  lv_cname.
            ENDIF.
            SORT lt_customer BY Customer.
            DELETE ADJACENT DUPLICATES FROM lt_customer COMPARING Customer.

            lv_customer_total = lines( lt_customer ).

            page_customer(
              EXPORTING io_request = io_request
              CHANGING  ct_data    = lt_customer
            ).

            IF io_request->is_data_requested( ).
              io_response->set_data( lt_customer ).
            ENDIF.

            IF io_request->is_total_numb_of_rec_requested( ).
              io_response->set_total_number_of_records( lv_customer_total ).
            ENDIF.


          WHEN 'ZCE_OPEN_SO_F4'.

            IF lv_customer IS INITIAL.

              SELECT DISTINCT
                     so~SalesOrder,
                     so~SoldToParty AS Customer,
                     cu~CustomerName AS CustomerName
                FROM I_SalesOrder AS so
                LEFT OUTER JOIN I_Customer AS cu
                  ON cu~Customer = so~SoldToParty
                WHERE so~SoldToParty <> ''
                INTO CORRESPONDING FIELDS OF TABLE @lt_so.

            ELSE.

              SELECT DISTINCT
                     so~SalesOrder,
                     so~SoldToParty AS Customer,
                     cu~CustomerName AS CustomerName
                FROM I_SalesOrder AS so
                LEFT OUTER JOIN I_Customer AS cu
                  ON cu~Customer = so~SoldToParty
                WHERE so~SoldToParty = @lv_customer
                INTO CORRESPONDING FIELDS OF TABLE @lt_so.

            ENDIF.
            IF  lv_customer IS NOT INITIAL.
               DELETE lt_so WHERE Customer <> lv_customer.
            ENDIF.
            IF lv_sales_order IS NOT INITIAL.
             DELETE lt_so WHERE SalesOrder <> lv_sales_order.
            ENDIF.

            SORT lt_so BY SalesOrder Customer.
            DELETE ADJACENT DUPLICATES FROM lt_so COMPARING SalesOrder Customer.

            lv_so_total = lines( lt_so ).

            page_so(
              EXPORTING io_request = io_request
              CHANGING  ct_data    = lt_so
            ).

            IF io_request->is_data_requested( ).
              io_response->set_data( lt_so ).
            ENDIF.

            IF io_request->is_total_numb_of_rec_requested( ).
              io_response->set_total_number_of_records( lv_so_total ).
            ENDIF.


          WHEN 'ZCE_OPEN_SO_ITEM_F4'.

            IF lv_sales_order IS INITIAL.

              SELECT DISTINCT
                     item~SalesOrder,
                     item~SalesOrderItem,
                     item~Material,
                     item~SalesOrderItemText AS MaterialDesc,
                     item~Plant
                FROM I_SalesOrderItem AS item
                INTO CORRESPONDING FIELDS OF TABLE @lt_item.

            ELSE.

              SELECT DISTINCT
                     item~SalesOrder,
                     item~SalesOrderItem,
                     item~Material,
                     item~SalesOrderItemText AS MaterialDesc,
                     item~Plant
                FROM I_SalesOrderItem AS item
                WHERE item~SalesOrder = @lv_sales_order
                INTO CORRESPONDING FIELDS OF TABLE @lt_item.

            ENDIF.

            SORT lt_item BY SalesOrder SalesOrderItem.
            DELETE ADJACENT DUPLICATES FROM lt_item COMPARING SalesOrder SalesOrderItem.

            lv_item_total = lines( lt_item ).

            page_item(
              EXPORTING io_request = io_request
              CHANGING  ct_data    = lt_item
            ).

            IF io_request->is_data_requested( ).
              io_response->set_data( lt_item ).
            ENDIF.

            IF io_request->is_total_numb_of_rec_requested( ).
              io_response->set_total_number_of_records( lv_item_total ).
            ENDIF.


          WHEN OTHERS.

            CLEAR lt_so.

            IF io_request->is_data_requested( ).
              io_response->set_data( lt_so ).
            ENDIF.

            IF io_request->is_total_numb_of_rec_requested( ).
              io_response->set_total_number_of_records( CONV int8( 0 ) ).
            ENDIF.

        ENDCASE.

      CATCH cx_root INTO DATA(lx_root).

        CLEAR lt_so.

        IF io_request->is_data_requested( ).
          io_response->set_data( lt_so ).
        ENDIF.

        IF io_request->is_total_numb_of_rec_requested( ).
          io_response->set_total_number_of_records( CONV int8( 0 ) ).
        ENDIF.

    ENDTRY.

  ENDMETHOD.


  METHOD page_customer.

    DATA lt_paged TYPE STANDARD TABLE OF zce_open_so_customer_f4.

    DATA(lv_top)  = io_request->get_paging( )->get_page_size( ).
    DATA(lv_skip) = io_request->get_paging( )->get_offset( ).

    IF lv_top < 0.
      lv_top = lines( ct_data ).
    ENDIF.

    DATA(lv_index) = 0.

    LOOP AT ct_data ASSIGNING FIELD-SYMBOL(<ls_data>).
      lv_index += 1.

      IF lv_index > lv_skip AND lv_index <= lv_skip + lv_top.
        APPEND <ls_data> TO lt_paged.
      ENDIF.
    ENDLOOP.

    ct_data = lt_paged.

  ENDMETHOD.


  METHOD page_so.

    DATA lt_paged TYPE STANDARD TABLE OF zce_open_so_f4.

    DATA(lv_top)  = io_request->get_paging( )->get_page_size( ).
    DATA(lv_skip) = io_request->get_paging( )->get_offset( ).

    IF lv_top < 0.
      lv_top = lines( ct_data ).
    ENDIF.

    DATA(lv_index) = 0.

    LOOP AT ct_data ASSIGNING FIELD-SYMBOL(<ls_data>).
      lv_index += 1.

      IF lv_index > lv_skip AND lv_index <= lv_skip + lv_top.
        APPEND <ls_data> TO lt_paged.
      ENDIF.
    ENDLOOP.

    ct_data = lt_paged.

  ENDMETHOD.


  METHOD page_item.

    DATA lt_paged TYPE STANDARD TABLE OF zce_open_so_item_f4.

    DATA(lv_top)  = io_request->get_paging( )->get_page_size( ).
    DATA(lv_skip) = io_request->get_paging( )->get_offset( ).

    IF lv_top < 0.
      lv_top = lines( ct_data ).
    ENDIF.

    DATA(lv_index) = 0.

    LOOP AT ct_data ASSIGNING FIELD-SYMBOL(<ls_data>).
      lv_index += 1.

      IF lv_index > lv_skip AND lv_index <= lv_skip + lv_top.
        APPEND <ls_data> TO lt_paged.
      ENDIF.
    ENDLOOP.

    ct_data = lt_paged.

  ENDMETHOD.
ENDCLASS.
