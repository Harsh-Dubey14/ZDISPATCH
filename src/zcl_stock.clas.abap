CLASS zcl_stock DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.
    INTERFACES if_rap_query_provider.
  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.



CLASS ZCL_STOCK IMPLEMENTATION.


  METHOD if_rap_query_provider~select.

    DATA lt_result TYPE STANDARD TABLE OF zce_box_stock.
    DATA lt_paged  TYPE STANDARD TABLE OF zce_box_stock.
    DATA lv_sales_order      TYPE zi_set_item-salesorder.
    DATA lv_sales_order_item TYPE zi_set_item-salesorderitem.
    DATA lv_batch            TYPE zi_set_item-Batch.

    DATA lv_customer         TYPE kunnr.

    TRY.
        DATA(lt_filter) = io_request->get_filter( )->get_as_ranges( ).
        LOOP AT lt_filter INTO DATA(ls_filter).
          CASE to_upper( ls_filter-name ).
            WHEN 'SALESORDER'.
              IF ls_filter-range IS NOT INITIAL.
                lv_sales_order = ls_filter-range[ 1 ]-low.
              ENDIF.

            WHEN 'SALESORDERITEM'.
              IF ls_filter-range IS NOT INITIAL.
                lv_sales_order_item = ls_filter-range[ 1 ]-low.
              ENDIF.
            WHEN 'BATCH_BOX'.
              IF ls_filter-range IS NOT INITIAL.
                lv_batch = ls_filter-range[ 1 ]-low.
              ENDIF.
          ENDCASE.
        ENDLOOP.

        CONDENSE:
          lv_sales_order      NO-GAPS,
          lv_sales_order_item NO-GAPS.

        IF lv_sales_order IS NOT INITIAL AND strlen( lv_sales_order ) < 10.
          lv_sales_order = |{ lv_sales_order WIDTH = 10 ALIGN = RIGHT PAD = '0' }|.
        ENDIF.

        " Handle leading zeros for SalesOrderItem (POSNR is length 6)
        IF lv_sales_order_item IS NOT INITIAL AND strlen( lv_sales_order_item ) < 6.
          lv_sales_order_item = |{ lv_sales_order_item WIDTH = 6 ALIGN = RIGHT PAD = '0' }|.
        ENDIF.

        IF lv_sales_order IS INITIAL AND lv_customer IS INITIAL.

             SELECT *
              FROM ztbox_item_311 "ztb_set_item
              where recdbatch <> ''
*              WHERE sales_order = @lv_sales_order
*                AND sales_order_item = @lv_sales_order_item
                INTO TABLE @DATA(it_box1).

          SELECT *
              FROM i_salesorderitem
              FOR ALL ENTRIES IN @it_box1
              WHERE salesorder = @it_box1-sales_order "lv_sales_order
                AND salesorderitem = @it_box1-sales_order_item "lv_sales_order_item
              INTO TABLE @DATA(it_so).

          SELECT *
              FROM i_product
              FOR ALL ENTRIES IN @it_so
              WHERE product = @it_so-product
              INTO TABLE @DATA(it_prod).

          TYPES: BEGIN OF ty_style,
                   style TYPE ztstyle_matrix-style,
                 END OF ty_style.

          DATA: lt_style TYPE TABLE OF ty_style.

          lt_style = VALUE #(
            FOR ls_prod IN it_prod
            ( style = CONV ztstyle_matrix-style(
                        ls_prod-yy1_stylecode1_prd ) )
          ).

          DELETE ADJACENT DUPLICATES FROM lt_style COMPARING style.

          SELECT *
            FROM ztstyle_matrix
            FOR ALL ENTRIES IN @lt_style
            WHERE style = @lt_style-style
            INTO TABLE @DATA(it_ss).

*          APPEND VALUE #(
*            setitemkey = cl_system_uuid=>create_uuid_c32_static( )
*            status     = 'ERROR'
*            message    = 'Sales Order or Customer are mandatory inputs'
*          ) TO lt_result.

        ELSE.

*            SELECT *
*                from ZI_BARCODE_MOVEMENT_REPORT
*                where SalesOrder = @lv_sales_order
*                  and SalesOrderItem = @lv_sales_order_item
*                  into TABLE @data(it_box).

          SELECT *
              FROM ztbox_item_311 "ztb_set_item
              WHERE sales_order = @lv_sales_order
                AND sales_order_item = @lv_sales_order_item
                and recdbatch <> ''
                INTO TABLE @it_box1.

          SELECT *
              FROM i_salesorderitem
              WHERE salesorder = @lv_sales_order
                AND salesorderitem = @lv_sales_order_item
              INTO TABLE @it_so.

          SELECT *
              FROM i_product
              FOR ALL ENTRIES IN @it_so
              WHERE product = @it_so-product
              INTO TABLE @it_prod.

*          TYPES: BEGIN OF ty_style,
*                   style TYPE ztstyle_matrix-style,
*                 END OF ty_style.

*          DATA: lt_style TYPE TABLE OF ty_style.

          lt_style = VALUE #(
            FOR ls_prod IN it_prod
            ( style = CONV ztstyle_matrix-style(
                        ls_prod-yy1_stylecode1_prd ) )
          ).

          DELETE ADJACENT DUPLICATES FROM lt_style COMPARING style.

          SELECT *
            FROM ztstyle_matrix
            FOR ALL ENTRIES IN @it_box1 "lt_style
            WHERE style = @it_box1-style_name "style
            INTO TABLE @it_ss.

        endif.
          IF lv_batch IS NOT INITIAL.
            DELETE it_box1 WHERE recdbatch <> lv_batch.
          ENDIF.
          LOOP AT it_box1 INTO DATA(wa_box).

          READ TABLE it_so into DATA(wa_so) with key salesorder = wa_box-sales_order SalesOrderItem = wa_box-sales_order_item.
          READ TABLE it_prod into DATA(wa_prod) with key Product = wa_so-Product.
          READ TABLE it_ss into DATA(wa_ss) WITH KEY style =  wa_prod-YY1_StyleCode1_PRD
          color_name = wa_box-color sizes = wa_box-zsize.


            APPEND VALUE #(
                  setitemkey      = cl_system_uuid=>create_uuid_c32_static( )
                  salesorder      = wa_box-sales_order
                  salesorderitem  = wa_box-sales_order_item
                  plant           = wa_box-plant
                  batch_sort_string  = wa_ss-zcomb
                  quantity          = wa_box-quantity
                  batch_box        = wa_box-recdbatch "recbatch
                  batch_set        = wa_box-batch
                  material_code        = wa_so-product
*                  storage_location
              ) TO lt_result.
          clear : wa_so,wa_prod,wa_ss.
          ENDLOOP.

          DATA(lv_top)  = io_request->get_paging( )->get_page_size( ).
    DATA(lv_skip) = io_request->get_paging( )->get_offset( ).
    IF lv_top < 0.
      lv_top = lines( lt_result ).
    ENDIF.
    DATA(lv_index) = 0.
    LOOP AT lt_result INTO DATA(ls_result).
      lv_index += 1.
      IF lv_index > lv_skip AND lv_index <= lv_skip + lv_top.
        APPEND ls_result TO lt_paged.
      ENDIF.
    ENDLOOP.
    " Return data and record count to framework
    IF io_request->is_data_requested( ).
      io_response->set_data( lt_paged ).
    ENDIF.
    IF io_request->is_total_numb_of_rec_requested( ).
      io_response->set_total_number_of_records(
        CONV int8( lines( lt_result ) )
      ).
    ENDIF.

*        ENDIF.

    ENDTRY.

  ENDMETHOD.
ENDCLASS.
