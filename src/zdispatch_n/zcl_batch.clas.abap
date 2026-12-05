CLASS zcl_batch DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_rap_query_provider.
  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.



CLASS ZCL_BATCH IMPLEMENTATION.


  METHOD if_rap_query_provider~select.

    "==============================================================
    " FINAL RESULT
    "==============================================================
    DATA lt_result TYPE STANDARD TABLE OF zce_dispatch_batch.
    DATA lt_paged  TYPE STANDARD TABLE OF zce_dispatch_batch.

    "==============================================================
    " BOX PACKING TABLES
    "==============================================================
    DATA lt_box_pack_raw TYPE STANDARD TABLE OF ztbox_pack_i311.
    DATA lt_size_group   TYPE STANDARD TABLE OF ztbox_pack_i311.
    DATA lt_batch_group  TYPE STANDARD TABLE OF ztbox_pack_i311.

    "==============================================================
    " LOCAL TYPES FOR SIZE-SET PROCESSING
    "==============================================================
    TYPES:
      BEGIN OF ty_allowed_size,
        set_no TYPE i,
        seq_no TYPE i,
        zsize  TYPE char10,
      END OF ty_allowed_size.

    TYPES:
      BEGIN OF ty_batch_size,
        style_name TYPE ztbox_pack_i311-style_name,
        recdbatch  TYPE ztbox_pack_i311-recdbatch,
        zsize      TYPE ztbox_pack_i311-zsize,
      END OF ty_batch_size.

    TYPES:
      BEGIN OF ty_invalid_batch,
        style_name TYPE ztbox_pack_i311-style_name,
        recdbatch  TYPE ztbox_pack_i311-recdbatch,
      END OF ty_invalid_batch.

    DATA lt_allowed_sizes   TYPE STANDARD TABLE OF ty_allowed_size.
    DATA lt_batch_sizes     TYPE STANDARD TABLE OF ty_batch_size.
    DATA lt_invalid_batches TYPE STANDARD TABLE OF ty_invalid_batch.

    DATA lt_size_sets  TYPE STANDARD TABLE OF string.
    DATA lt_set_tokens TYPE STANDARD TABLE OF string.

    "==============================================================
    " 1. GET FILTERS
    "==============================================================
    DATA(lt_filter_cond) =
      io_request->get_filter( )->get_as_ranges( ).

    "==============================================================
    " 2. GET PAGING  (MUST happen before any RETURN)
    "==============================================================
    DATA(lv_top) =
      io_request->get_paging( )->get_page_size( ).

    DATA(lv_skip) =
      io_request->get_paging( )->get_offset( ).

    "==============================================================
    " 3. FILTER RANGES
    "==============================================================
    DATA(lr_sales_order) =
      VALUE #( lt_filter_cond[ name = 'SALESORDER' ]-range OPTIONAL ).

    DATA(lr_sales_item) =
      VALUE #( lt_filter_cond[ name = 'SALESORDERITEM' ]-range OPTIONAL ).

    DATA(lr_product) =
      VALUE #( lt_filter_cond[ name = 'PRODUCT' ]-range OPTIONAL ).

    DATA(lr_plant) =
      VALUE #( lt_filter_cond[ name = 'PLANT' ]-range OPTIONAL ).

    DATA(lr_batch) =
      VALUE #( lt_filter_cond[ name = 'BATCH' ]-range OPTIONAL ).

    DATA(lr_color) =
      VALUE #( lt_filter_cond[ name = 'COLOR' ]-range OPTIONAL ).

    DATA(lr_del) =
      VALUE #( lt_filter_cond[ name = 'DELIVERY' ]-range OPTIONAL ).

    "==============================================================
    " 4. SINGLE FILTER VALUES
    "==============================================================
    DATA(lv_color) =
      VALUE #( lt_filter_cond[ name = 'COLOR' ]-range[ 1 ]-low OPTIONAL ).

    DATA(lv_sorder) =
      VALUE #( lt_filter_cond[ name = 'SALESORDER' ]-range[ 1 ]-low OPTIONAL ).

    DATA(lv_sitem) =
      VALUE #( lt_filter_cond[ name = 'SALESORDERITEM' ]-range[ 1 ]-low OPTIONAL ).

    DATA(lv_del) =
      VALUE #( lt_filter_cond[ name = 'DELIVERY' ]-range[ 1 ]-low OPTIONAL ).

    DATA(lv_product) =
      VALUE #( lt_filter_cond[ name = 'PRODUCT' ]-range[ 1 ]-low OPTIONAL ).

    DATA(lv_batch) =
      VALUE #( lt_filter_cond[ name = 'BATCH' ]-range[ 1 ]-low OPTIONAL ).

    DATA(lv_plant) =
      VALUE #( lt_filter_cond[ name = 'PLANT' ]-range[ 1 ]-low OPTIONAL ).

    "==============================================================
    " 5. READ SIZE-SET INPUT
    "   L/2XL              -> one set
    "   L/2XL,L/3XL        -> two alternative sets
    "==============================================================
    DATA(lv_raw_size) =
      CONV string(
        VALUE #( lt_filter_cond[ name = 'ZSIZE' ]-range[ 1 ]-low OPTIONAL ) ).

    CONDENSE lv_raw_size NO-GAPS.

    REPLACE ALL OCCURRENCES OF '.' IN lv_raw_size WITH '/'.

    "==============================================================
    " SIZE SET REQUIRED
    "==============================================================
    IF lv_raw_size IS INITIAL.

      APPEND VALUE #(
        salesorder     = lv_sorder
        salesorderitem = lv_sitem
        product        = lv_product
        batch          = lv_batch
        plant          = lv_plant
        messagetype    = 'E'
        message        = 'Size set is required.'
      ) TO lt_result.

      IF io_request->is_data_requested( ).
        io_response->set_data( lt_result ).
      ENDIF.

      IF io_request->is_total_numb_of_rec_requested( ).
        io_response->set_total_number_of_records( CONV int8( lines( lt_result ) ) ).
      ENDIF.

      RETURN.

    ENDIF.

    "==============================================================
    " 6. PARSE ALLOWED SIZE SETS
    "==============================================================
    SPLIT lv_raw_size AT ',' INTO TABLE lt_size_sets.

    DATA(lv_set_no) = 0.

    LOOP AT lt_size_sets INTO DATA(lv_size_set).

      CONDENSE lv_size_set NO-GAPS.
      CHECK lv_size_set IS NOT INITIAL.

      lv_set_no += 1.

      CLEAR lt_set_tokens.
      SPLIT lv_size_set AT '/' INTO TABLE lt_set_tokens.

      DATA(lv_seq_no) = 0.

      LOOP AT lt_set_tokens INTO DATA(lv_size_token).

        CONDENSE lv_size_token NO-GAPS.
        CHECK lv_size_token IS NOT INITIAL.

        lv_seq_no += 1.

        APPEND VALUE #(
          set_no = lv_set_no
          seq_no = lv_seq_no
          zsize  = CONV #( lv_size_token )
        ) TO lt_allowed_sizes.

      ENDLOOP.

    ENDLOOP.

    "==============================================================
    " 7. CHECK PRODUCT IN BOX PACKING
    "==============================================================
    SELECT SINGLE style_name
      FROM ztbox_pack_i311
      WHERE style_name IN @lr_product
      INTO @DATA(lv_check_product).

    IF sy-subrc <> 0.

      APPEND VALUE #(
        salesorder     = lv_sorder
        salesorderitem = lv_sitem
        product        = lv_product
        batch          = lv_batch
        plant          = lv_plant
        zsize          = CONV #( lv_raw_size )
        messagetype    = 'E'
        message        = |No box packing record found for product { lv_product }.|
      ) TO lt_result.

      IF io_request->is_data_requested( ).
        io_response->set_data( lt_result ).
      ENDIF.

      IF io_request->is_total_numb_of_rec_requested( ).
        io_response->set_total_number_of_records( CONV int8( lines( lt_result ) ) ).
      ENDIF.

      RETURN.

    ENDIF.

    "==============================================================
    " 8. CHECK PRODUCT + RECEIVING BATCH  (Input Batch = RECDBATCH)
    "==============================================================
    SELECT SINGLE recdbatch
      FROM ztbox_pack_i311
      WHERE style_name IN @lr_product
        AND recdbatch  IN @lr_batch
      INTO @DATA(lv_check_batch).

    IF sy-subrc <> 0.

      APPEND VALUE #(
        salesorder     = lv_sorder
        salesorderitem = lv_sitem
        product        = lv_product
        batch          = lv_batch
        plant          = lv_plant
        zsize          = CONV #( lv_raw_size )
        messagetype    = 'E'
        message        = |Batch { lv_batch } is not linked to product { lv_product }.|
      ) TO lt_result.

      IF io_request->is_data_requested( ).
        io_response->set_data( lt_result ).
      ENDIF.

      IF io_request->is_total_numb_of_rec_requested( ).
        io_response->set_total_number_of_records( CONV int8( lines( lt_result ) ) ).
      ENDIF.

      RETURN.

    ENDIF.

    "==============================================================
    " 9. READ ALL BOX PACKING SIZES
    "    Do NOT filter by SO / SO item / ZSIZE / Plant here.
    "==============================================================
    IF lv_color = 'MIX'.

      SELECT
        box_pack_id, item_id, sales_order, sales_order_item,
        batch, production_order, style_name, quantity, zsize,
        color, recdbatch, barcode, created_by, created_at,
        changed_by, changed_at, local_last_changed_at
        FROM ztbox_pack_i311
        WHERE style_name IN @lr_product
          AND recdbatch  IN @lr_batch
        INTO CORRESPONDING FIELDS OF TABLE @lt_box_pack_raw.

    ELSE.

      SELECT
        box_pack_id, item_id, sales_order, sales_order_item,
        batch, production_order, style_name, quantity, zsize,
        color, recdbatch, barcode, created_by, created_at,
        changed_by, changed_at, local_last_changed_at
        FROM ztbox_pack_i311
        WHERE style_name IN @lr_product
          AND recdbatch  IN @lr_batch
          AND color      IN @lr_color
        INTO CORRESPONDING FIELDS OF TABLE @lt_box_pack_raw.

    ENDIF.

    DELETE lt_box_pack_raw WHERE recdbatch IS INITIAL.

    "==============================================================
    " COLOR VALIDATION
    "==============================================================
    IF lt_box_pack_raw IS INITIAL.

      APPEND VALUE #(
        salesorder     = lv_sorder
        salesorderitem = lv_sitem
        product        = lv_product
        batch          = lv_batch
        plant          = lv_plant
        color          = lv_color
        zsize          = CONV #( lv_raw_size )
        messagetype    = 'E'
        message        = |No box packing data found for product { lv_product } batch { lv_batch } color { lv_color }.|
      ) TO lt_result.

      IF io_request->is_data_requested( ).
        io_response->set_data( lt_result ).
      ENDIF.

      IF io_request->is_total_numb_of_rec_requested( ).
        io_response->set_total_number_of_records( CONV int8( lines( lt_result ) ) ).
      ENDIF.

      RETURN.

    ENDIF.

    "==============================================================
    " 10. BUILD UNIQUE ACTUAL SIZE LIST FOR EACH BATCH
    "==============================================================
    LOOP AT lt_box_pack_raw INTO DATA(ls_size_raw).

      CHECK ls_size_raw-zsize IS NOT INITIAL.

      READ TABLE lt_batch_sizes TRANSPORTING NO FIELDS
        WITH KEY style_name = ls_size_raw-style_name
                 recdbatch  = ls_size_raw-recdbatch
                 zsize      = ls_size_raw-zsize.

      IF sy-subrc <> 0.
        APPEND VALUE #(
          style_name = ls_size_raw-style_name
          recdbatch  = ls_size_raw-recdbatch
          zsize      = ls_size_raw-zsize
        ) TO lt_batch_sizes.
      ENDIF.

    ENDLOOP.

    "==============================================================
    " 11. VALIDATE ACTUAL SIZE SET OF EACH BATCH
    "==============================================================
    LOOP AT lt_box_pack_raw INTO DATA(ls_validate)
      GROUP BY ( style_name = ls_validate-style_name
                 recdbatch  = ls_validate-recdbatch )
      ASSIGNING FIELD-SYMBOL(<ls_validate_key>).

      DATA(lv_batch_allowed) = abap_false.
      DATA(lv_matching_set)  = 0.

      DATA lv_allowed_set_no TYPE i.

      LOOP AT lt_size_sets INTO DATA(lv_allowed_set).

        lv_allowed_set_no = sy-tabix.
        DATA(lv_this_set_valid) = abap_true.

        LOOP AT lt_batch_sizes INTO DATA(ls_actual_size)
          WHERE style_name = <ls_validate_key>-style_name
            AND recdbatch  = <ls_validate_key>-recdbatch.

          READ TABLE lt_allowed_sizes TRANSPORTING NO FIELDS
            WITH KEY set_no = lv_allowed_set_no
                     zsize  = ls_actual_size-zsize.

          IF sy-subrc <> 0.
            lv_this_set_valid = abap_false.
            EXIT.
          ENDIF.

        ENDLOOP.

        IF lv_this_set_valid = abap_true.
          lv_batch_allowed = abap_true.
          lv_matching_set  = lv_allowed_set_no.
          EXIT.
        ENDIF.

      ENDLOOP.

      "----------------------------------------------------------
      " DIFFERENT SIZE SET
      "----------------------------------------------------------
      IF lv_batch_allowed = abap_false.

        DATA(lv_actual_sizeset) = VALUE string( ).

        LOOP AT lt_batch_sizes INTO ls_actual_size
          WHERE style_name = <ls_validate_key>-style_name
            AND recdbatch  = <ls_validate_key>-recdbatch.

          IF lv_actual_sizeset IS INITIAL.
            lv_actual_sizeset = ls_actual_size-zsize.
          ELSE.
            lv_actual_sizeset = |{ lv_actual_sizeset }/{ ls_actual_size-zsize }|.
          ENDIF.

        ENDLOOP.

        READ TABLE lt_box_pack_raw INTO DATA(ls_invalid_source)
          WITH KEY style_name = <ls_validate_key>-style_name
                   recdbatch  = <ls_validate_key>-recdbatch.

        APPEND VALUE #(
          style_name = <ls_validate_key>-style_name
          recdbatch  = <ls_validate_key>-recdbatch
        ) TO lt_invalid_batches.

        APPEND VALUE #(
          boxpackid       = ls_invalid_source-box_pack_id
          itemid          = ls_invalid_source-item_id
          salesorder      = lv_sorder
          salesorderitem  = lv_sitem
          product         = <ls_validate_key>-style_name
          batch           = <ls_validate_key>-recdbatch
          plant           = lv_plant
          color           = COND #( WHEN lv_color = 'MIX' THEN 'MIX' ELSE ls_invalid_source-color )
          zsize           = CONV #( lv_actual_sizeset )
          productionorder = ls_invalid_source-production_order
          stylename       = ls_invalid_source-style_name
          recdbatch       = ls_invalid_source-recdbatch
          barcode         = ls_invalid_source-barcode
          messagetype     = 'E'
          message         = |Batch { <ls_validate_key>-recdbatch } has different size set { lv_actual_sizeset }. Requested size set is { lv_raw_size }.|
        ) TO lt_result.

      ENDIF.

    ENDLOOP.

    "==============================================================
    " 12. REMOVE INVALID SIZE-SET BATCHES
    "==============================================================
    LOOP AT lt_invalid_batches INTO DATA(ls_invalid_batch).

      DELETE lt_box_pack_raw
        WHERE style_name = ls_invalid_batch-style_name
          AND recdbatch  = ls_invalid_batch-recdbatch.

    ENDLOOP.

    "==============================================================
    " IF ALL BATCHES FAILED SIZE-SET VALIDATION
    "==============================================================
    IF lt_box_pack_raw IS INITIAL.

      IF io_request->is_data_requested( ).
        io_response->set_data( lt_result ).
      ENDIF.

      IF io_request->is_total_numb_of_rec_requested( ).
        io_response->set_total_number_of_records( CONV int8( lines( lt_result ) ) ).
      ENDIF.

      RETURN.

    ENDIF.

    "==============================================================
    " 13. READ CURRENT STOCK
    "    Do NOT filter SDDOCUMENT here (need all to validate SO link).
    "==============================================================
    DATA(lv_currency) = 'INR'.

    SELECT
      product,
      plant,
      storagelocation,
      batch,
      sddocument,
      matlwrhsstkqtyinmatlbaseunit
      FROM i_stockquantitycurrentvalue_2( p_displaycurrency = @lv_currency )
      WHERE product IN @lr_product
        AND plant   IN @lr_plant
        AND batch   IN @lr_batch
        AND matlwrhsstkqtyinmatlbaseunit <> 0
        AND valuationareatype = '1'
      INTO TABLE @DATA(lt_stock_raw).

    "==============================================================
    " NO PHYSICAL STOCK
    "==============================================================
    IF lt_stock_raw IS INITIAL.

      READ TABLE lt_box_pack_raw INTO DATA(ls_stock_error_source) INDEX 1.

      APPEND VALUE #(
        boxpackid       = ls_stock_error_source-box_pack_id
        itemid          = ls_stock_error_source-item_id
        salesorder      = lv_sorder
        salesorderitem  = lv_sitem
        product         = lv_product
        batch           = lv_batch
        plant           = lv_plant
        color           = lv_color
        zsize           = ls_stock_error_source-zsize
        productionorder = ls_stock_error_source-production_order
        stylename       = ls_stock_error_source-style_name
        recdbatch       = ls_stock_error_source-recdbatch
        barcode         = ls_stock_error_source-barcode
        messagetype     = 'E'
        message         = |No current stock found for product { lv_product } batch { lv_batch } in plant { lv_plant }.|
      ) TO lt_result.

      IF io_request->is_data_requested( ).
        io_response->set_data( lt_result ).
      ENDIF.

      IF io_request->is_total_numb_of_rec_requested( ).
        io_response->set_total_number_of_records( CONV int8( lines( lt_result ) ) ).
      ENDIF.

      RETURN.

    ENDIF.

    "==============================================================
    " 14. CREATE ELIGIBLE STOCK
    "    Allowed: SDDOCUMENT blank OR = requested Sales Order
    "==============================================================
    DATA lt_stock LIKE lt_stock_raw.

    LOOP AT lt_stock_raw INTO DATA(ls_stock_raw).

      IF ls_stock_raw-sddocument IS NOT INITIAL
         AND ls_stock_raw-sddocument <> lv_sorder.
        CONTINUE.
      ENDIF.

      READ TABLE lt_stock ASSIGNING FIELD-SYMBOL(<ls_stock>)
        WITH KEY product         = ls_stock_raw-product
                 plant           = ls_stock_raw-plant
                 storagelocation = ls_stock_raw-storagelocation
                 batch           = ls_stock_raw-batch.

      IF sy-subrc = 0.
        <ls_stock>-matlwrhsstkqtyinmatlbaseunit =
            <ls_stock>-matlwrhsstkqtyinmatlbaseunit
          + ls_stock_raw-matlwrhsstkqtyinmatlbaseunit.
      ELSE.
        APPEND ls_stock_raw TO lt_stock.
      ENDIF.

    ENDLOOP.

    "==============================================================
    " 15. FIRST BOX-PACK GROUPING  (Product + Recv Batch + Size)
    "==============================================================
    LOOP AT lt_box_pack_raw INTO DATA(ls_box_raw).

      READ TABLE lt_size_group ASSIGNING FIELD-SYMBOL(<ls_size_group>)
        WITH KEY style_name = ls_box_raw-style_name
                 recdbatch  = ls_box_raw-recdbatch
                 zsize      = ls_box_raw-zsize.

      IF sy-subrc = 0.
        <ls_size_group>-quantity = <ls_size_group>-quantity + ls_box_raw-quantity.
      ELSE.
        APPEND ls_box_raw TO lt_size_group.
      ENDIF.

    ENDLOOP.

    "==============================================================
    " 16. SECOND GROUPING  (Product + Receiving Batch)
    "==============================================================
    LOOP AT lt_size_group INTO DATA(ls_size_group).

      READ TABLE lt_batch_group ASSIGNING FIELD-SYMBOL(<ls_batch_group>)
        WITH KEY style_name = ls_size_group-style_name
                 recdbatch  = ls_size_group-recdbatch.

      IF sy-subrc = 0.
        <ls_batch_group>-quantity = <ls_batch_group>-quantity + ls_size_group-quantity.
      ELSE.
        APPEND ls_size_group TO lt_batch_group.
      ENDIF.

    ENDLOOP.

    "==============================================================
    " 17. BUILD FINAL SIZE FOR VALID BATCH (user's requested order)
    "==============================================================
    LOOP AT lt_batch_group ASSIGNING <ls_batch_group>.

      CLEAR <ls_batch_group>-zsize.

      DATA(lv_final_matching_set) = 0.

      LOOP AT lt_size_sets INTO lv_allowed_set.

        lv_allowed_set_no = sy-tabix.
        lv_this_set_valid = abap_true.

        LOOP AT lt_batch_sizes INTO ls_actual_size
          WHERE style_name = <ls_batch_group>-style_name
            AND recdbatch  = <ls_batch_group>-recdbatch.

          READ TABLE lt_allowed_sizes TRANSPORTING NO FIELDS
            WITH KEY set_no = lv_allowed_set_no
                     zsize  = ls_actual_size-zsize.

          IF sy-subrc <> 0.
            lv_this_set_valid = abap_false.
            EXIT.
          ENDIF.

        ENDLOOP.

        IF lv_this_set_valid = abap_true.
          lv_final_matching_set = lv_allowed_set_no.
          EXIT.
        ENDIF.

      ENDLOOP.

      LOOP AT lt_allowed_sizes INTO DATA(ls_allowed_size)
        WHERE set_no = lv_final_matching_set.

        READ TABLE lt_batch_sizes TRANSPORTING NO FIELDS
          WITH KEY style_name = <ls_batch_group>-style_name
                   recdbatch  = <ls_batch_group>-recdbatch
                   zsize      = ls_allowed_size-zsize.

        IF sy-subrc = 0.
          IF <ls_batch_group>-zsize IS INITIAL.
            <ls_batch_group>-zsize = ls_allowed_size-zsize.
          ELSE.
            <ls_batch_group>-zsize = |{ <ls_batch_group>-zsize }/{ ls_allowed_size-zsize }|.
          ENDIF.
        ENDIF.

      ENDLOOP.

    ENDLOOP.

    "==============================================================
    " 18. CHECK DELIVERY ASSIGNMENT
    "==============================================================
    SELECT
      deliverydocument,
      deliverydocumentitem,
      product,
      batch
      FROM i_deliverydocumentitem
      WHERE product IN @lr_product
        AND batch   IN @lr_batch
        AND batch   <> ''
      INTO TABLE @DATA(lt_assigned_batches).

    SORT lt_assigned_batches BY product batch deliverydocument deliverydocumentitem.

    "==============================================================
    " 19. READ MATERIAL DOCUMENT
    "==============================================================
    SELECT
      materialdocumentyear,
      materialdocument,
      materialdocumentitem,
      plant,
      storagelocation,
      issuingorreceivingstorageloc,
      issgorrcvgbatch,
      isautomaticallycreated,
      material
      FROM i_materialdocumentitem_2
      WHERE issgorrcvgbatch IN @lr_batch
        AND isautomaticallycreated <> 'X'
      INTO TABLE @DATA(lt_matdoc).

    SORT lt_matdoc BY issgorrcvgbatch
                      materialdocumentyear DESCENDING
                      materialdocument     DESCENDING
                      materialdocumentitem DESCENDING.

    "==============================================================
    " 20. READ BAG UOM
    "==============================================================
    SELECT
      product,
      alternativeunit,
      quantitynumerator,
      quantitydenominator
      FROM i_productunitsofmeasure
      WHERE product IN @lr_product
        AND alternativeunit = 'BAG'
      INTO TABLE @DATA(lt_uom).

    SORT lt_uom BY product.

    "==============================================================
    " 20a. READ MATERIAL BASE UNIT
    "==============================================================
    SELECT product,
           baseunit
      FROM i_product
      WHERE product IN @lr_product
      INTO TABLE @DATA(lt_prod_base).

    SORT lt_prod_base BY product.

    "==============================================================
    " 21. BUILD FINAL RESULT
    "==============================================================
    LOOP AT lt_batch_group INTO DATA(ls_batch_group).

      "============================================================
      " A. DELIVERY ALREADY ASSIGNED
      "============================================================
      READ TABLE lt_assigned_batches INTO DATA(ls_assigned_batch)
        WITH KEY product = ls_batch_group-style_name
                 batch   = ls_batch_group-recdbatch
        BINARY SEARCH.

      IF sy-subrc = 0.

        APPEND VALUE #(
          boxpackid       = ls_batch_group-box_pack_id
          itemid          = ls_batch_group-item_id
          salesorder      = lv_sorder
          salesorderitem  = lv_sitem
          product         = ls_batch_group-style_name
          batch           = ls_batch_group-recdbatch
          color           = COND #( WHEN lv_color = 'MIX' THEN 'MIX' ELSE ls_batch_group-color )
          zsize           = ls_batch_group-zsize
          productionorder = ls_batch_group-production_order
          stylename       = ls_batch_group-style_name
          recdbatch       = ls_batch_group-recdbatch
          barcode         = ls_batch_group-barcode
          delivery        = ls_assigned_batch-deliverydocument
          messagetype     = 'E'
          message         = |Batch { ls_batch_group-recdbatch } is already assigned to delivery { ls_assigned_batch-deliverydocument } item { ls_assigned_batch-deliverydocumentitem }.|
        ) TO lt_result.

        CONTINUE.

      ENDIF.

      "============================================================
      " B. FIND ELIGIBLE STOCK
      "============================================================
      READ TABLE lt_stock INTO DATA(ls_stock)
        WITH KEY product = ls_batch_group-style_name
                 batch   = ls_batch_group-recdbatch.

      IF sy-subrc <> 0.

        DATA(lv_other_so) = VALUE string( ).

        LOOP AT lt_stock_raw INTO DATA(ls_other_stock)
          WHERE product = ls_batch_group-style_name
            AND batch   = ls_batch_group-recdbatch.

          IF ls_other_stock-sddocument IS NOT INITIAL
             AND ls_other_stock-sddocument <> lv_sorder.
            lv_other_so = ls_other_stock-sddocument.
            EXIT.
          ENDIF.

        ENDLOOP.

        IF lv_other_so IS NOT INITIAL.

          APPEND VALUE #(
            boxpackid       = ls_batch_group-box_pack_id
            itemid          = ls_batch_group-item_id
            plant           = lv_plant
            salesorder      = lv_sorder
            salesorderitem  = lv_sitem
            product         = ls_batch_group-style_name
            batch           = ls_batch_group-recdbatch
            color           = COND #( WHEN lv_color = 'MIX' THEN 'MIX' ELSE ls_batch_group-color )
            zsize           = ls_batch_group-zsize
            productionorder = ls_batch_group-production_order
            stylename       = ls_batch_group-style_name
            recdbatch       = ls_batch_group-recdbatch
            barcode         = ls_batch_group-barcode
            messagetype     = 'E'
            message         = |Batch { ls_batch_group-recdbatch } stock is linked to Sales Order { lv_other_so }. Requested Sales Order is { lv_sorder }.|
          ) TO lt_result.

          CONTINUE.

        ENDIF.

        APPEND VALUE #(
          boxpackid       = ls_batch_group-box_pack_id
          itemid          = ls_batch_group-item_id
          plant           = lv_plant
          salesorder      = lv_sorder
          salesorderitem  = lv_sitem
          product         = ls_batch_group-style_name
          batch           = ls_batch_group-recdbatch
          color           = COND #( WHEN lv_color = 'MIX' THEN 'MIX' ELSE ls_batch_group-color )
          zsize           = ls_batch_group-zsize
          productionorder = ls_batch_group-production_order
          stylename       = ls_batch_group-style_name
          recdbatch       = ls_batch_group-recdbatch
          barcode         = ls_batch_group-barcode
          messagetype     = 'E'
          message         = |No available stock found for batch { ls_batch_group-recdbatch } in plant { lv_plant }.|
        ) TO lt_result.

        CONTINUE.

      ENDIF.

      "============================================================
      " C. STORAGE LOCATION
      "============================================================
      DATA(lv_from_sto) = VALUE lgort_d( ).
      DATA(lv_to_sto)   = VALUE lgort_d( ).

      READ TABLE lt_matdoc INTO DATA(ls_matdoc)
        WITH KEY issgorrcvgbatch = ls_batch_group-recdbatch.

      IF sy-subrc = 0.
        lv_from_sto = ls_matdoc-storagelocation.
        lv_to_sto   = ls_matdoc-issuingorreceivingstorageloc.
      ENDIF.

      "============================================================
      " D. BAG CONVERSION LOOKUP
      "============================================================
      DATA lv_qty TYPE dmbtr.
      CLEAR lv_qty.

      READ TABLE lt_uom INTO DATA(ls_uom)
        WITH KEY product = ls_batch_group-style_name
        BINARY SEARCH.

      IF sy-subrc <> 0.

        APPEND VALUE #(
          boxpackid       = ls_batch_group-box_pack_id
          itemid          = ls_batch_group-item_id
          plant           = ls_stock-plant
          storageloc      = ls_stock-storagelocation
          salesorder      = lv_sorder
          salesorderitem  = lv_sitem
          product         = ls_batch_group-style_name
          batch           = ls_batch_group-recdbatch
          color           = COND #( WHEN lv_color = 'MIX' THEN 'MIX' ELSE ls_batch_group-color )
          zsize           = ls_batch_group-zsize
          productionorder = ls_batch_group-production_order
          stylename       = ls_batch_group-style_name
          recdbatch       = ls_batch_group-recdbatch
          barcode         = ls_batch_group-barcode
          from_sto_lock   = lv_from_sto
          to_sto_lock     = lv_to_sto
          messagetype     = 'E'
          message         = |BAG conversion is not maintained for product { ls_batch_group-style_name }.|
        ) TO lt_result.

        CONTINUE.

      ENDIF.

      IF ls_uom-quantitynumerator IS INITIAL.

        APPEND VALUE #(
          boxpackid       = ls_batch_group-box_pack_id
          itemid          = ls_batch_group-item_id
          plant           = ls_stock-plant
          storageloc      = ls_stock-storagelocation
          salesorder      = lv_sorder
          salesorderitem  = lv_sitem
          product         = ls_batch_group-style_name
          batch           = ls_batch_group-recdbatch
          color           = COND #( WHEN lv_color = 'MIX' THEN 'MIX' ELSE ls_batch_group-color )
          zsize           = ls_batch_group-zsize
          productionorder = ls_batch_group-production_order
          stylename       = ls_batch_group-style_name
          recdbatch       = ls_batch_group-recdbatch
          barcode         = ls_batch_group-barcode
          from_sto_lock   = lv_from_sto
          to_sto_lock     = lv_to_sto
          messagetype     = 'E'
          message         = |Invalid BAG conversion maintained for product { ls_batch_group-style_name }.|
        ) TO lt_result.

        CONTINUE.

      ENDIF.

      "============================================================
      " E. BASE-UNIT QTY + BAG QTY FROM CURRENT STOCK
      "    matlwrhsstkqtyinmatlbaseunit is already in base unit.
      "============================================================
      DATA(lv_qty_base) = ls_stock-matlwrhsstkqtyinmatlbaseunit.  " base-unit qty

      IF ls_uom-quantitydenominator IS NOT INITIAL.
        lv_qty = lv_qty_base
               * ls_uom-quantitydenominator
               / ls_uom-quantitynumerator.
      ELSE.
        lv_qty = lv_qty_base
               / ls_uom-quantitynumerator.
      ENDIF.

      "============================================================
      " F. UNITS + FINAL COLOR
      "============================================================
      DATA(lv_base_unit) =
        VALUE meins( lt_prod_base[ product = ls_batch_group-style_name ]-baseunit OPTIONAL ).

      DATA(lv_final_color) = ls_batch_group-color.
      IF lv_color = 'MIX'.
        lv_final_color = 'MIX'.
      ENDIF.

      "============================================================
      " G. SUCCESS
      "============================================================
      APPEND VALUE #(
        boxpackid          = ls_batch_group-box_pack_id
        itemid             = ls_batch_group-item_id
        plant              = ls_stock-plant
        salesorder         = lv_sorder
        salesorderitem     = lv_sitem
        product            = ls_batch_group-style_name
        batch              = ls_batch_group-recdbatch
        quantity           = lv_qty                       " BAG value
        quantityunit       = ls_uom-alternativeunit  "'BAG'                        " dispatch unit
        quantitybase       = lv_qty_base                  " base-unit value
        quantitybaseunit   = lv_base_unit                 " material base UoM
        color              = lv_final_color
        zsize              = ls_batch_group-zsize
        productionorder    = ls_batch_group-production_order
        stylename          = ls_batch_group-style_name
        recdbatch          = ls_batch_group-recdbatch
        barcode            = ls_batch_group-barcode
        storageloc         = ls_stock-storagelocation
        from_sto_lock      = lv_from_sto
        to_sto_lock        = lv_to_sto
        delivery           = lv_del
        createdby          = ls_batch_group-created_by
        createdat          = ls_batch_group-created_at
        changedby          = ls_batch_group-changed_by
        changedat          = ls_batch_group-changed_at
        locallastchangedat = ls_batch_group-local_last_changed_at
        messagetype        = 'S'
        message            = |Batch { ls_batch_group-recdbatch } is available.|
      ) TO lt_result.

    ENDLOOP.

    "==============================================================
    " 22. FINAL SAFETY
    "==============================================================
    IF lt_result IS INITIAL.

      APPEND VALUE #(
        salesorder     = lv_sorder
        salesorderitem = lv_sitem
        product        = lv_product
        batch          = lv_batch
        plant          = lv_plant
        color          = lv_color
        zsize          = CONV #( lv_raw_size )
        messagetype    = 'E'
        message        = 'No valid dispatch batch found for the supplied criteria.'
      ) TO lt_result.

    ENDIF.

    "==============================================================
    " 23. PAGING
    "==============================================================
    IF lv_top < 0.
      lv_top = lines( lt_result ).
    ENDIF.

    DATA(lv_index) = 0.

    LOOP AT lt_result INTO DATA(ls_result).

      lv_index += 1.

      IF lv_index > lv_skip
         AND lv_index <= lv_skip + lv_top.
        APPEND ls_result TO lt_paged.
      ENDIF.

    ENDLOOP.

    "==============================================================
    " 24. SET DATA
    "==============================================================
    IF io_request->is_data_requested( ).
      io_response->set_data( lt_paged ).
    ENDIF.

    "==============================================================
    " 25. TOTAL COUNT
    "==============================================================
    IF io_request->is_total_numb_of_rec_requested( ).
      io_response->set_total_number_of_records( CONV int8( lines( lt_result ) ) ).
    ENDIF.

  ENDMETHOD.
ENDCLASS.
