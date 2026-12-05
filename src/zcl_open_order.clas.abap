CLASS zcl_open_order DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.
    INTERFACES if_rap_query_provider.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.



CLASS ZCL_OPEN_ORDER IMPLEMENTATION.


  METHOD if_rap_query_provider~select.

    TYPES: BEGIN OF ty_stock_sum,
             sales_order      TYPE ztbox_item_311-sales_order,
             sales_order_item TYPE ztbox_item_311-sales_order_item,
             batch            TYPE ztbox_item_311-recdbatch,
             stock_value      TYPE i_stockquantitycurrentvalue_2-stockvalueindisplaycurrency,
             stock_qty        TYPE i_stockquantitycurrentvalue_2-matlwrhsstkqtyinmatlbaseunit,
           END OF ty_stock_sum.
    DATA : lt_stock_sum   TYPE TABLE OF ty_stock_sum.
*                     WITH UNIQUE KEY sales_order sales_order_item batch.
    DATA: ls_stock_sum TYPE ty_stock_sum.
    DATA lt_result TYPE STANDARD TABLE OF zce_open_sales_ord.
    DATA lt_paged  TYPE STANDARD TABLE OF zce_open_sales_ord.
    DATA lv_vbeln TYPE vbeln_va.
    DATA(lt_filter_cond) = io_request->get_filter( )->get_as_ranges( ).

    DATA(lr_sales_order) = VALUE #( lt_filter_cond[ name = 'SALESORDER'     ]-range OPTIONAL ).
    DATA(lr_sales_item)  = VALUE #( lt_filter_cond[ name = 'SALESORDERITEM' ]-range OPTIONAL ).
    DATA(lr_customer)    = VALUE #( lt_filter_cond[ name = 'CUSTOMER'       ]-range OPTIONAL ).
*    DATA lv_salesorder TYPE abap.char(10).
    LOOP AT lr_sales_order ASSIGNING FIELD-SYMBOL(<fs_range>).

  DATA(lv_len) = strlen( <fs_range>-low ).

  IF lv_len < 10.
    <fs_range>-low = repeat( val = '0' occ = 10 - lv_len ) && <fs_range>-low.
  ENDIF.

ENDLOOP.

    LOOP AT lr_sales_order ASSIGNING FIELD-SYMBOL(<ls_so>).
      IF <ls_so>-low  IS NOT INITIAL.
        <ls_so>-low  = |{ <ls_so>-low  ALPHA = IN }|.
      ENDIF.
      IF <ls_so>-high IS NOT INITIAL.
        <ls_so>-high = |{ <ls_so>-high ALPHA = IN }|.
      ENDIF.
    ENDLOOP.

    LOOP AT lr_customer ASSIGNING FIELD-SYMBOL(<ls_cust>).
      IF <ls_cust>-low  IS NOT INITIAL.
        <ls_cust>-low  = |{ <ls_cust>-low  ALPHA = IN }|.
      ENDIF.
      IF <ls_cust>-high IS NOT INITIAL.
        <ls_cust>-high = |{ <ls_cust>-high ALPHA = IN }|.
      ENDIF.
    ENDLOOP.

    LOOP AT lr_sales_item ASSIGNING FIELD-SYMBOL(<ls_it>).
      IF <ls_it>-low  IS NOT INITIAL AND strlen( <ls_it>-low )  < 6.
        <ls_it>-low  = |{ <ls_it>-low  WIDTH = 6 ALIGN = RIGHT PAD = '0' }|.
      ENDIF.
      IF <ls_it>-high IS NOT INITIAL AND strlen( <ls_it>-high ) < 6.
        <ls_it>-high = |{ <ls_it>-high WIDTH = 6 ALIGN = RIGHT PAD = '0' }|.
      ENDIF.
    ENDLOOP.

    SELECT *
      FROM i_salesorder
      WHERE soldtoparty IN @lr_customer
        AND salesorder  IN @lr_sales_order
      INTO TABLE @DATA(it_so).

    " Guard FOR ALL ENTRIES against an empty driver table
    IF it_so IS NOT INITIAL.

      SELECT *
        FROM zi_ysd02
        FOR ALL ENTRIES IN @it_so
        WHERE salesdocument = @it_so-salesorder
          AND customer      = @it_so-soldtoparty
          AND overallstatus IN ( 'Open', 'In Process' )
        INTO TABLE @DATA(it_item).

      SELECT *
        FROM zi_sm_qty_items "zi_str_qty_item
        FOR ALL ENTRIES IN @it_item
        WHERE salesorder = @it_item-salesdocument "salesorder
          AND salesorderitem = @it_item-item
          AND zcomb <> ''
        INTO TABLE @DATA(it_hdr).



      " Restrict to the requested item(s) - now range based,
      " so it supports single value, multiple values and intervals
      IF lr_sales_item IS NOT INITIAL.
        DELETE it_item WHERE item NOT IN lr_sales_item.
      ENDIF.


      SELECT *
        FROM i_stockquantitycurrentvalue_2(
                                            p_displaycurrency  = 'INR' )
        FOR ALL ENTRIES IN @it_item
        WHERE product = @it_item-product
          AND plant   = @it_item-plant
          AND  matlwrhsstkqtyinmatlbaseunit NE '0'
          AND  matlwrhsstkqtyinmatlbaseunit NE ''
        INTO TABLE @DATA(it_stock).

      IF it_stock[] IS NOT INITIAL.
        SELECT * FROM ztb_set_item "ztset_item
        FOR ALL ENTRIES IN @it_stock
        WHERE sales_order = @it_stock-sddocument
        AND   sales_order_item = @it_stock-sddocumentitem
        AND   batch            = @it_stock-batch
        AND   recbatch <> ''
        INTO TABLE @DATA(it_setpack_itm).

        IF it_setpack_itm[] IS NOT INITIAL.
          SELECT * FROM ztbox_item_311
            FOR ALL ENTRIES IN @it_setpack_itm
            WHERE sales_order = @it_setpack_itm-sales_order
            AND   sales_order_item = @it_setpack_itm-sales_order_item
            AND   batch            = @it_setpack_itm-recbatch "recdbatch
            AND   recdbatch <> ''
            INTO TABLE @DATA(it_boxpack_itm).
        ENDIF.
        IF it_boxpack_itm IS NOT INITIAL.
          SELECT *
       FROM i_stockquantitycurrentvalue_2(
                                           p_displaycurrency  = 'INR' )
       FOR ALL ENTRIES IN @it_boxpack_itm
       WHERE product = @it_boxpack_itm-style_name "product
         AND plant   = @it_boxpack_itm-plant
         AND batch   = @it_boxpack_itm-recdbatch
         AND  matlwrhsstkqtyinmatlbaseunit NE '0'
         AND  matlwrhsstkqtyinmatlbaseunit NE ''
         AND  stockvalueindisplaycurrency <> '0.00'
       INTO TABLE @DATA(it_stock1).
        ENDIF.
      ENDIF.

      IF it_stock[] IS NOT INITIAL.

      ENDIF.

      DATA: lv_stock_value TYPE i_stockquantitycurrentvalue_2-stockvalueindisplaycurrency,
            lv_stock_qty   TYPE i_stockquantitycurrentvalue_2-matlwrhsstkqtyinmatlbaseunit.

      LOOP AT it_item INTO DATA(wa_item).

        LOOP AT it_hdr INTO DATA(wa_hdr)
             WHERE salesorder     = wa_item-salesdocument
               AND salesorderitem = wa_item-item.

          LOOP AT it_stock INTO DATA(wa_stock)
        WHERE sddocument     = wa_hdr-salesorder
          AND sddocumentitem = wa_hdr-salesorderitem.

            "----------------------------------------------------------
            " 2) Find matching set item
            "----------------------------------------------------------
            LOOP AT it_setpack_itm INTO DATA(wa_setpack)
                 WHERE sales_order      = wa_stock-sddocument
                   AND sales_order_item = wa_stock-sddocumentitem
                   AND batch            = wa_stock-batch.

              "--------------------------------------------------------
              " 3) Find matching box item
              "--------------------------------------------------------
              LOOP AT it_boxpack_itm INTO DATA(wa_boxpack)
                   WHERE sales_order      = wa_setpack-sales_order
                     AND sales_order_item = wa_setpack-sales_order_item
                     AND batch            = wa_setpack-recbatch
                     AND recdbatch        <> ''.

                CLEAR: lv_stock_value, lv_stock_qty.

                "------------------------------------------------------
                " 4) Sum stock value/qty from it_stock1
                "    Match:
                "    product = style_name
                "    plant   = plant
                "    batch   = recdbatch
                "------------------------------------------------------
                LOOP AT it_stock1 INTO DATA(wa_stock1)
                     WHERE product = wa_boxpack-style_name
                       AND plant   = wa_boxpack-plant
                       AND batch   = wa_boxpack-recdbatch.

                  lv_stock_value = lv_stock_value + wa_stock1-stockvalueindisplaycurrency.
                  lv_stock_qty   = lv_stock_qty   + wa_stock1-matlwrhsstkqtyinmatlbaseunit.

                ENDLOOP.
              ENDLOOP.
            ENDLOOP.
          ENDLOOP.

          SELECT SINGLE *
                    FROM ZI_Str_QTY_ITEM
                    WHERE salesorder = @wa_item-salesdocument
                      AND salesorderitem = @wa_item-item
                      AND zcomb = @wa_hdr-zcomb
                      INTO @DATA(wa_string).

          SELECT SUM( box_Quantity )
                 FROM ZI_BARCODE_MOVEMENT_REPORT
                 WHERE set_set_SalesOrder =  @wa_item-salesdocument
                   AND set_SalesOrderItem =  @wa_item-item
                   AND set_Batch  =  @wa_hdr-zcomb
                   INTO @DATA(LV_BOX).


          APPEND VALUE #(
              setitemkey     = cl_system_uuid=>create_uuid_c32_static( )
              salesorder     = wa_item-salesdocument
              salesorderitem = wa_item-item
              plant          = wa_item-plant
*                  sstring        = wa_hdr-zcomb
              sstring        = wa_hdr-zcomb "<fs_setbox>-box_recdbatch
              customer       = wa_item-customer
              material       = wa_item-product
              matdesc        = wa_item-description
              ordqty         = wa_string-total "wa_item-orderquantity
              pendqty        = wa_item-pendingorderqty
              avaqty         = LV_BOX "lv_stock_qty "wa_item-<fs_setbox>-box_qty
          ) TO lt_result.
          CLEAR : wa_hdr,  wa_string,wa_stock,wa_stock1,wa_boxpack,wa_setpack, LV_BOX.
        ENDLOOP.
      ENDLOOP.
    ENDIF.
    delete lt_result WHERE ordqty = '0.00'.
    "------------------------------------------------------------
    " Pagination (unchanged)
    "------------------------------------------------------------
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

  ENDMETHOD.
ENDCLASS.
