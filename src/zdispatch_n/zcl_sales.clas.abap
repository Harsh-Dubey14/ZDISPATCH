**CLASS zcl_sales DEFINITION
**  PUBLIC
**  FINAL
**  CREATE PUBLIC .
**
**  PUBLIC SECTION.
**    INTERFACES if_rap_query_provider.
**  PROTECTED SECTION.
**  PRIVATE SECTION.
**    TYPES: BEGIN OF ty_dgrp,
**             delivery   TYPE zce_dispatch_sales-delivery,
**             parentitem TYPE i_deliverydocumentitem-deliverydocumentitem,
**             disqty     TYPE zce_dispatch_sales-disqty,
**             pstatus    TYPE zce_dispatch_sales-pstatus,
**             goods      TYPE zce_dispatch_sales-goods,
**           END OF ty_dgrp.
**ENDCLASS.
**
**
**
**CLASS zcl_sales IMPLEMENTATION.
**
**
**  METHOD if_rap_query_provider~select.
**
**    DATA lt_result TYPE STANDARD TABLE OF zce_dispatch_sales.
**    DATA lt_paged  TYPE STANDARD TABLE OF zce_dispatch_sales.
**    DATA lt_dgrp   TYPE SORTED TABLE OF ty_dgrp WITH UNIQUE KEY delivery parentitem.
**
**    DATA(lt_filter_cond) = io_request->get_filter( )->get_as_ranges( ).
**
**
**
**
**    DATA(lr_sales_order) = VALUE #( lt_filter_cond[ name = 'SALESORDER' ]-range OPTIONAL ).
**    DATA(lr_sales_item)  = VALUE #( lt_filter_cond[ name = 'SALESORDERITEM' ]-range OPTIONAL ).
**    DATA(lr_product)     = VALUE #( lt_filter_cond[ name = 'PRODUCT' ]-range OPTIONAL ).
**    DATA(lr_plant)       = VALUE #( lt_filter_cond[ name = 'PLANT' ]-range OPTIONAL ).
**    DATA(lr_customer)    = VALUE #( lt_filter_cond[ name = 'CUSTOMER' ]-range OPTIONAL ).
**    DATA(lr_pstatus)     = VALUE #( lt_filter_cond[ name = 'PSTATUS' ]-range OPTIONAL ).
**    DATA(lr_goods)       = VALUE #( lt_filter_cond[ name = 'GOODS' ]-range OPTIONAL ).
**    DATA(lr_del)         = VALUE #( lt_filter_cond[ name = 'DELIVERY' ]-range OPTIONAL ).
**
**    DATA lv_wob TYPE p LENGTH 8 DECIMALS 3.   " gms<>C & pick<>C
**    DATA lv_wb  TYPE p LENGTH 8 DECIMALS 3.   " gms<>C & pick =C
**    DATA lv_wb_base  TYPE p LENGTH 8 DECIMALS 3.   " NEW
**    DATA lv_wob_base TYPE p LENGTH 8 DECIMALS 3.   " NEW
**    "============================================================
**    " 1. Base: sales items
**    "============================================================
***    SELECT salesdocument, salesdocumentitem, product, plant,
***           orderquantity, orderquantityunit,
***           yy1_brand_n1_sdi, yy1_size1_sdi, yy1_color1_sdi,
***           soldtoparty, confddelivqtyinorderqtyunit
***      FROM i_salesdocumentitem
***      WHERE salesdocument     IN @lr_sales_order
***        AND salesdocumentitem IN @lr_sales_item
***        AND product           IN @lr_product
***        AND plant             IN @lr_plant
***        AND soldtoparty       IN @lr_customer
***      INTO TABLE @DATA(lt_sales_items).
**
**    " ----------------------------------------------------------------
**    " If a delivery number is supplied, resolve the SO documents it
**    " references, and restrict the base selection to them.
**    " (Empty range = no restriction, so this is a no-op when no delivery.)
**    " ----------------------------------------------------------------
**    DATA lr_so_from_del TYPE RANGE OF i_salesdocumentitem-salesdocument.
**
**    IF lr_del IS NOT INITIAL.
**      SELECT referencesddocument
**        FROM i_deliverydocumentitem
**        WHERE deliverydocument IN @lr_del
**        INTO TABLE @DATA(lt_del_ref).
**
**      IF lt_del_ref IS INITIAL.
**        RETURN.                      " delivery references nothing in scope
**      ENDIF.
**
**      lr_so_from_del = VALUE #( FOR d IN lt_del_ref
**                               ( sign = 'I' option = 'EQ' low = d-referencesddocument ) ).
**      SORT lr_so_from_del.
**      DELETE ADJACENT DUPLICATES FROM lr_so_from_del COMPARING ALL FIELDS.
**    ENDIF.
**
**    SELECT salesdocument, salesdocumentitem, product, plant,
**           orderquantity, orderquantityunit,
**           yy1_brand_n1_sdi, yy1_size1_sdi, yy1_color1_sdi,
**           soldtoparty, confddelivqtyinorderqtyunit
**      FROM i_salesdocumentitem
**      WHERE salesdocument     IN @lr_sales_order
**        AND salesdocument     IN @lr_so_from_del
**        AND salesdocumentitem IN @lr_sales_item
**        AND product           IN @lr_product
**        AND plant             IN @lr_plant
**        AND soldtoparty       IN @lr_customer
**        AND salesorganization <> '1000'
**      INTO TABLE @DATA(lt_sales_items).
**
**    IF lt_sales_items IS INITIAL.
**      RETURN.
**    ENDIF.
**
**    "============================================================
**    " 2. Bulk master/transaction data (NO selects in loops)
**    "============================================================
**    " 2a. Delivery items that reference these SO items (standard CDS)
**    SELECT deliverydocument, deliverydocumentitem, higherlvlitmofbatspltitm,
**           referencesddocument, referencesddocumentitem,
**           actualdeliveryquantity, pickingstatus, goodsmovementstatus
**      FROM i_deliverydocumentitem
**      FOR ALL ENTRIES IN @lt_sales_items
**      WHERE referencesddocument     = @lt_sales_items-salesdocument
**        AND referencesddocumentitem = @lt_sales_items-salesdocumentitem
**      INTO TABLE @DATA(lt_dlv).
**    SORT lt_dlv BY referencesddocument referencesddocumentitem.
**
**    " ranges for stock / delivery-sum selects
**    DATA lr_prod TYPE RANGE OF i_salesdocumentitem-product.
**    DATA lr_plnt TYPE RANGE OF i_salesdocumentitem-plant.
**    lr_prod = VALUE #( FOR s IN lt_sales_items ( sign = 'I' option = 'EQ' low = s-product ) ).
**    lr_plnt = VALUE #( FOR s IN lt_sales_items ( sign = 'I' option = 'EQ' low = s-plant ) ).
**    SORT: lr_prod, lr_plnt.
**    DELETE ADJACENT DUPLICATES FROM lr_prod COMPARING ALL FIELDS.
**    DELETE ADJACENT DUPLICATES FROM lr_plnt COMPARING ALL FIELDS.
**
**    " 2b. Stock per product + plant
**    SELECT product, plant,
**           SUM( matlwrhsstkqtyinmatlbaseunit ) AS stock_qty
**      FROM i_stockquantitycurrentvalue_2( p_displaycurrency = 'INR' )
**      WITH PRIVILEGED ACCESS
**      WHERE product           IN @lr_prod
**        AND plant             IN @lr_plnt
**        AND valuationareatype = '3'
**      GROUP BY product, plant
**      INTO TABLE @DATA(lt_stock).
**    SORT lt_stock BY product plant.
**
**    " 2c. UoM rows (BAG + sales unit)
**    SELECT product, alternativeunit, baseunit,
**           quantitynumerator, quantitydenominator
**      FROM i_productunitsofmeasure
**      FOR ALL ENTRIES IN @lt_sales_items
**      WHERE product = @lt_sales_items-product
**      INTO TABLE @DATA(lt_uom).
**    SORT lt_uom BY product alternativeunit.
**
**    " 2d. Delivery qty grouped by product/plant/status (zwbqty / zwobqty)
**    SELECT product, plant, pickingstatus, goodsmovementstatus,
**       SUM( actualdeliveryquantity )       AS qty,
**       SUM( actualdeliveredqtyinbaseunit ) AS qty_base
**  FROM i_deliverydocumentitem AS di
**  WHERE product IN @lr_prod
**    AND plant   IN @lr_plnt
**    AND EXISTS ( SELECT salesdocument
**                   FROM i_salesdocument AS so
**                  WHERE so~salesdocument    = di~referencesddocument
**                    AND so~salesorganization <> '1000' )
**  GROUP BY product, plant, pickingstatus, goodsmovementstatus
**  INTO TABLE @DATA(lt_delsum).
**    SORT lt_delsum BY product plant.
**
**    " 2e. Customer names
**    SELECT businesspartner, businesspartnerfullname
**      FROM i_businesspartner
**      FOR ALL ENTRIES IN @lt_sales_items
**      WHERE businesspartner = @lt_sales_items-soldtoparty
**      INTO TABLE @DATA(lt_bp).
**    SORT lt_bp BY businesspartner.
**
**    "============================================================
**    " 3. Build result (lookups only, no DB)
**    "============================================================
**    LOOP AT lt_sales_items INTO DATA(ls_si).
**
**      DATA lv_flag TYPE abap_boolean.
**      CLEAR lv_flag.
**
**      " --- stock ---
**      READ TABLE lt_stock INTO DATA(ls_stk)
**           WITH KEY product = ls_si-product plant = ls_si-plant BINARY SEARCH.
**      DATA(lv_stock_qty) = COND #( WHEN sy-subrc = 0 THEN ls_stk-stock_qty ELSE 0 ).
**
**      " --- BAG qty ---
**      READ TABLE lt_uom INTO DATA(ls_bag)
**           WITH KEY product = ls_si-product alternativeunit = 'BAG' BINARY SEARCH.
**      DATA(lv_qty) = COND dmbtr(
**        WHEN sy-subrc = 0 AND ls_bag-quantitynumerator IS NOT INITIAL
**        THEN lv_stock_qty / ls_bag-quantitynumerator ELSE 0 ).
**
**      " --- sales -> base UoM factor ---
**      READ TABLE lt_uom INTO DATA(ls_uom)
**           WITH KEY product = ls_si-product
**                    alternativeunit = ls_si-orderquantityunit BINARY SEARCH.
**      IF sy-subrc <> 0.
**        CLEAR ls_uom.
**      ENDIF.
**
**      DATA lv_orderqty_base TYPE zce_dispatch_sales-orderqtybase.
**      lv_orderqty_base = COND #(
**        WHEN ls_uom-quantitydenominator IS NOT INITIAL
**        THEN ls_si-orderquantity * ls_uom-quantitynumerator / ls_uom-quantitydenominator
**        ELSE ls_si-orderquantity ).
**
**      " --- delivery status sums (zwbqty / zwobqty) ---
****      CLEAR: lv_wob, lv_wb.
****      LOOP AT lt_delsum INTO DATA(ls_ds)
****        WHERE product = ls_si-product AND plant = ls_si-plant.
****        CHECK ls_ds-goodsmovementstatus <> 'C'.
****        IF ls_ds-pickingstatus = 'C'.
****          lv_wb  += ls_ds-qty.
****        ELSE.
****          lv_wob += ls_ds-qty.
****        ENDIF.
****      ENDLOOP.
**      CLEAR: lv_wob, lv_wb, lv_wb_base, lv_wob_base.
**      LOOP AT lt_delsum INTO DATA(ls_ds)
**        WHERE product = ls_si-product AND plant = ls_si-plant.
**        CHECK ls_ds-goodsmovementstatus <> 'C'.
**        IF ls_ds-pickingstatus = 'C'.
**          lv_wb       += ls_ds-qty.
**          lv_wb_base  += ls_ds-qty_base.
**        ELSE.
**          lv_wob      += ls_ds-qty.
**          lv_wob_base += ls_ds-qty_base.
**        ENDIF.
**      ENDLOOP.
**
***      CLEAR: lv_wb_base, lv_wob_base.
***      lv_wb_base = COND #(
***        WHEN ls_uom-quantitydenominator IS NOT INITIAL
***        THEN lv_wb  * ls_uom-quantitynumerator / ls_uom-quantitydenominator
***        ELSE lv_wb ).
***      lv_wob_base = COND #(
***        WHEN ls_uom-quantitydenominator IS NOT INITIAL
***        THEN lv_wob * ls_uom-quantitynumerator / ls_uom-quantitydenominator
***        ELSE lv_wob ).
**
**      " --- delivered qty & pending ---
**      DATA lv_delivery_qty TYPE decfloat34.
**      CLEAR lv_delivery_qty.
**      LOOP AT lt_dlv INTO DATA(ls_dq)
**        WHERE referencesddocument     = ls_si-salesdocument
**          AND referencesddocumentitem = ls_si-salesdocumentitem.
**        lv_delivery_qty += ls_dq-actualdeliveryquantity.
**      ENDLOOP.
**      DATA(lv_pending_qty) = CONV decfloat34( ls_si-orderquantity ) - lv_delivery_qty.
**      IF lv_pending_qty < 0.
**        lv_pending_qty = 0.
**      ENDIF.
**
**      DATA lv_pending_base TYPE zce_dispatch_sales-pendingqtybase.
**      lv_pending_base = COND #(
**        WHEN ls_uom-quantitydenominator IS NOT INITIAL
**        THEN lv_pending_qty * ls_uom-quantitynumerator / ls_uom-quantitydenominator
**        ELSE lv_pending_qty ).
**
**      " --- customer name ---
**      READ TABLE lt_bp INTO DATA(ls_bp)
**           WITH KEY businesspartner = ls_si-soldtoparty BINARY SEARCH.
**
**      " --- common part of a result row (template) ---
**      DATA(ls_base) = VALUE zce_dispatch_sales(
**        salesorder     = ls_si-salesdocument
**        salesorderitem = ls_si-salesdocumentitem
**        product        = ls_si-product
**        plant          = ls_si-plant
**        orderqty       = ls_si-orderquantity
**        orderqtybase   = lv_orderqty_base
**        ordersalesunit = ls_si-orderquantityunit
**        orderbaseunit  = ls_uom-baseunit
**        pcqty          = ls_si-confddelivqtyinorderqtyunit
**        color          = ls_si-yy1_color1_sdi
**        zsize          = ls_si-yy1_size1_sdi
**        availableqty   = lv_stock_qty
**        availableqtybg = lv_qty
**        pendingqty     = lv_pending_qty
**        pendingqtybase   = lv_pending_base
**        pendingsalesunit = ls_si-orderquantityunit
**        pendingbaseunit  = ls_uom-baseunit
**        dissalesunit   = ls_si-orderquantityunit
**        disbaseunit    = ls_uom-baseunit
**        customer       = ls_si-soldtoparty
**        customername   = ls_bp-businesspartnerfullname
**        zwbqty         = lv_wb
**        zwbqtybase     = lv_wb_base
**        zwbsalesunit   = ls_si-orderquantityunit
**        zwbbaseunit    = ls_uom-baseunit
**        zwobqty        = lv_wob
**        zwobqtybase    = lv_wob_base
**        zwobsalesunit  = ls_si-orderquantityunit
**        zwobbaseunit   = ls_uom-baseunit
**        zunit          = ls_si-orderquantityunit ).
**
**      " --- club delivery items by delivery + PARENT item (batch splits rolled up) ---
**      CLEAR lt_dgrp.
**      LOOP AT lt_dlv INTO DATA(ls_d)
**        WHERE referencesddocument     = ls_si-salesdocument
**          AND referencesddocumentitem = ls_si-salesdocumentitem.
**
**        " parent item: HigherLevelItem if this is a batch split, else own item
**        DATA(lv_parent) = COND #( WHEN ls_d-higherlvlitmofbatspltitm IS NOT INITIAL
**                                  THEN ls_d-higherlvlitmofbatspltitm
**                                  ELSE ls_d-deliverydocumentitem ).
**
**        READ TABLE lt_dgrp ASSIGNING FIELD-SYMBOL(<g>)
**             WITH KEY delivery = ls_d-deliverydocument parentitem = lv_parent.
**        IF sy-subrc = 0.
**          <g>-disqty += ls_d-actualdeliveryquantity.
**          IF ls_d-pickingstatus       = 'C'. <g>-pstatus = 'C'. ENDIF.
**          IF ls_d-goodsmovementstatus = 'C'. <g>-goods   = 'C'. ENDIF.
**        ELSE.
**          INSERT VALUE #( delivery   = ls_d-deliverydocument
**                          parentitem = lv_parent
**                          disqty     = ls_d-actualdeliveryquantity
**                          pstatus    = ls_d-pickingstatus
**                          goods      = ls_d-goodsmovementstatus ) INTO TABLE lt_dgrp.
**        ENDIF.
**      ENDLOOP.
**
**      " --- one result row per (delivery + parent item) ---
**      LOOP AT lt_dgrp INTO DATA(ls_g).
**
**        DATA(lv_disqty) = ls_g-disqty.
**
**        DATA lv_disqty_base TYPE zce_dispatch_sales-disqtybase.
**        lv_disqty_base = COND #(
**          WHEN ls_uom-quantitydenominator IS NOT INITIAL
**          THEN lv_disqty * ls_uom-quantitynumerator / ls_uom-quantitydenominator
**          ELSE lv_disqty ).
**
**        APPEND VALUE #( BASE ls_base
**          disqty       = lv_disqty
**          disqtybase   = lv_disqty_base
**          zqty         = lv_disqty
**          delivery     = ls_g-delivery
**          deliveryitem = ls_g-parentitem
**          pstatus      = ls_g-pstatus
**          goods        = ls_g-goods ) TO lt_result.
**        lv_flag = abap_true.
**      ENDLOOP.
**
**      " --- pending-balance row ---
**      IF lv_flag = abap_true AND lv_pending_qty <> 0.
**        APPEND VALUE #( BASE ls_base pendingqty = lv_pending_qty ) TO lt_result.
**      ENDIF.
**
**      " --- no-delivery row ---
**      IF lv_flag = abap_false.
**        APPEND VALUE #( BASE ls_base
**          delivery     = ''
**          deliveryitem = '' ) TO lt_result.
**      ENDIF.
**
**    ENDLOOP.
**
**    "============================================================
**    " 4. Sort / filter / page
**    "============================================================
**    SORT lt_result BY salesorder salesorderitem ASCENDING.
**
**    IF lr_del     IS NOT INITIAL. DELETE lt_result WHERE delivery NOT IN lr_del.     ENDIF.
**    IF lr_pstatus IS NOT INITIAL. DELETE lt_result WHERE pstatus  NOT IN lr_pstatus. ENDIF.
**    IF lr_goods   IS NOT INITIAL. DELETE lt_result WHERE goods    NOT IN lr_goods.   ENDIF.
**
**    DATA(lv_top)  = io_request->get_paging( )->get_page_size( ).
**    DATA(lv_skip) = io_request->get_paging( )->get_offset( ).
**    IF lv_top < 0.
**      lv_top = lines( lt_result ).
**    ENDIF.
**
***    IF io_request->is_data_requested( ).
***      lt_paged = VALUE #( FOR i = lv_skip + 1 THEN i + 1
***                          UNTIL i > lv_skip + lv_top OR i > lines( lt_result )
***                          ( lt_result[ i ] ) ).
***      io_response->set_data( lt_paged ).
***    ENDIF.
**    IF io_request->is_data_requested( ).
**      DATA(lv_index) = 0.
**      LOOP AT lt_result INTO DATA(ls_pg).
**        lv_index += 1.
**        IF lv_index > lv_skip AND lv_index <= lv_skip + lv_top.
**          APPEND ls_pg TO lt_paged.
**        ENDIF.
**      ENDLOOP.
**      io_response->set_data( lt_paged ).
**    ENDIF.
**
**    IF io_request->is_total_numb_of_rec_requested( ).
**      io_response->set_total_number_of_records( CONV int8( lines( lt_result ) ) ).
**    ENDIF.
**
**  ENDMETHOD.
**ENDCLASS.
*
*
*
*
*CLASS zcl_sales DEFINITION
*  PUBLIC
*  FINAL
*  CREATE PUBLIC.
*
*  PUBLIC SECTION.
*    INTERFACES if_rap_query_provider.
*
*  PROTECTED SECTION.
*
*  PRIVATE SECTION.
*    " IMPORTANT: Verify these names in I_DeliveryDocumentItem in ADT.
*    " Replace them if your Shipping: Delivery Item fields have
*    " different published component names.
*    CONSTANTS gc_dlv_size_field  TYPE string VALUE 'YY1_SIZE1_DLI'.
*    CONSTANTS gc_dlv_color_field TYPE string VALUE 'YY1_COLOR1_DLI'.
*
*    TYPES: BEGIN OF ty_dgrp,
*             delivery       TYPE zce_dispatch_sales-delivery,
*             parentitem     TYPE i_deliverydocumentitem-deliverydocumentitem,
*             disqty         TYPE zce_dispatch_sales-disqty,
*             disqty_base    TYPE zce_dispatch_sales-disqtybase,
*             with_batch_qty    TYPE decfloat34,
*             with_batch_base   TYPE decfloat34,
*             without_batch_qty TYPE decfloat34,
*             without_batch_base TYPE decfloat34,
*             pstatus        TYPE zce_dispatch_sales-pstatus,
*             goods          TYPE zce_dispatch_sales-goods,
*             product        TYPE zce_dispatch_sales-product,
*             plant          TYPE zce_dispatch_sales-plant,
*             zsize          TYPE zce_dispatch_sales-zsize,
*             color          TYPE zce_dispatch_sales-color,
*             dis_sales_unit TYPE zce_dispatch_sales-dissalesunit,
*             dis_base_unit  TYPE zce_dispatch_sales-disbaseunit,
*             attr_priority  TYPE i,
*             size_priority  TYPE i,
*             color_priority TYPE i,
*           END OF ty_dgrp.
*
*    " Minimal projection for batch-split child items (no SELECT *).
*    TYPES: BEGIN OF ty_batch_split,
*             deliverydocument TYPE i_deliverydocumentitem-deliverydocument,
*             higherlvlitmofbatspltitm TYPE i_deliverydocumentitem-higherlvlitmofbatspltitm,
*             deliverydocumentitem TYPE i_deliverydocumentitem-deliverydocumentitem,
*             batch TYPE i_deliverydocumentitem-batch,
*             actualdeliveryquantity TYPE i_deliverydocumentitem-actualdeliveryquantity,
*             actualdeliveredqtyinbaseunit TYPE i_deliverydocumentitem-actualdeliveredqtyinbaseunit,
*             deliveryquantityunit TYPE i_deliverydocumentitem-deliveryquantityunit,
*             baseunit TYPE i_deliverydocumentitem-baseunit,
*             deliverytobasequantitynmrtr TYPE i_deliverydocumentitem-deliverytobasequantitynmrtr,
*             deliverytobasequantitydnmntr TYPE i_deliverydocumentitem-deliverytobasequantitydnmntr,
*           END OF ty_batch_split.
*ENDCLASS.
*
*
*CLASS zcl_sales IMPLEMENTATION.
*
*  METHOD if_rap_query_provider~select.
*
*    DATA lt_result TYPE STANDARD TABLE OF zce_dispatch_sales.
*    DATA lt_paged  TYPE STANDARD TABLE OF zce_dispatch_sales.
*    DATA lt_dgrp   TYPE SORTED TABLE OF ty_dgrp
*                   WITH UNIQUE KEY delivery parentitem.
*
*    "============================================================
*    " 1. OData filters
*    "============================================================
*    DATA(lt_filter_cond) = io_request->get_filter( )->get_as_ranges( ).
*
*    DATA(lr_sales_order) = VALUE #(
*      lt_filter_cond[ name = 'SALESORDER' ]-range OPTIONAL ).
*    DATA(lr_sales_item) = VALUE #(
*      lt_filter_cond[ name = 'SALESORDERITEM' ]-range OPTIONAL ).
*    DATA(lr_product) = VALUE #(
*      lt_filter_cond[ name = 'PRODUCT' ]-range OPTIONAL ).
*    DATA(lr_plant) = VALUE #(
*      lt_filter_cond[ name = 'PLANT' ]-range OPTIONAL ).
*    DATA(lr_customer) = VALUE #(
*      lt_filter_cond[ name = 'CUSTOMER' ]-range OPTIONAL ).
*    DATA(lr_pstatus) = VALUE #(
*      lt_filter_cond[ name = 'PSTATUS' ]-range OPTIONAL ).
*    DATA(lr_goods) = VALUE #(
*      lt_filter_cond[ name = 'GOODS' ]-range OPTIONAL ).
*    DATA(lr_del) = VALUE #(
*      lt_filter_cond[ name = 'DELIVERY' ]-range OPTIONAL ).
*
*    "============================================================
*    " 2. Delivery filter preprocessing
*    "============================================================
*    " Resolve delivery -> sales document ONLY when all the
*    " conditions specify real delivery numbers (inclusive EQ).
*    " For DELIVERY EQ '' or exclusion filters, do not prefilter.
*    DATA lv_specific_delivery TYPE abap_bool VALUE abap_false.
*
*    IF lr_del IS NOT INITIAL.
*      lv_specific_delivery = abap_true.
*      LOOP AT lr_del INTO DATA(ls_del_filter).
*        IF ls_del_filter-sign <> 'I'
*           OR ls_del_filter-option <> 'EQ'
*           OR ls_del_filter-low IS INITIAL.
*          lv_specific_delivery = abap_false.
*          EXIT.
*        ENDIF.
*      ENDLOOP.
*    ENDIF.
*
*    DATA lr_so_from_del TYPE RANGE OF
*      i_salesdocumentitem-salesdocument.
*
*    IF lv_specific_delivery = abap_true.
*      SELECT referencesddocument
*        FROM i_deliverydocumentitem
*        WHERE deliverydocument IN @lr_del
*        INTO TABLE @DATA(lt_del_ref).
*
*      IF lt_del_ref IS INITIAL.
*        IF io_request->is_data_requested( ).
*          io_response->set_data( lt_result ).
*        ENDIF.
*        IF io_request->is_total_numb_of_rec_requested( ).
*          io_response->set_total_number_of_records( 0 ).
*        ENDIF.
*        RETURN.
*      ENDIF.
*
*      lr_so_from_del = VALUE #(
*        FOR d IN lt_del_ref
*        ( sign = 'I' option = 'EQ'
*          low = d-referencesddocument ) ).
*      SORT lr_so_from_del.
*      DELETE ADJACENT DUPLICATES FROM lr_so_from_del
*        COMPARING ALL FIELDS.
*    ENDIF.
*
*    "============================================================
*    " 3. Base sales document items
*    "============================================================
*    " Use the sales document's OWN base unit and conversion ratio.
*    SELECT salesdocument,
*           salesdocumentitem,
*           product,
*           plant,
*           orderquantity,
*           orderquantityunit,
*           baseunit,
*           ordertobasequantitynmrtr,
*           ordertobasequantitydnmntr,
*           yy1_brand_n1_sdi,
*           yy1_size1_sdi,
*           yy1_color1_sdi,
*           soldtoparty,
*           confddelivqtyinorderqtyunit
*      FROM i_salesdocumentitem
*      WHERE salesdocument     IN @lr_sales_order
*        AND salesdocument     IN @lr_so_from_del
*        AND salesdocumentitem IN @lr_sales_item
*        AND product           IN @lr_product
*        AND plant             IN @lr_plant
*        AND soldtoparty       IN @lr_customer
*        AND salesorganization <> '1000'
*      INTO TABLE @DATA(lt_sales_items).
*
*    IF lt_sales_items IS INITIAL.
*      IF io_request->is_data_requested( ).
*        io_response->set_data( lt_result ).
*      ENDIF.
*      IF io_request->is_total_numb_of_rec_requested( ).
*        io_response->set_total_number_of_records( 0 ).
*      ENDIF.
*      RETURN.
*    ENDIF.
*
*    "============================================================
*    " 4. Bulk data selection
*    "============================================================
*    " Full delivery row is needed to read customer-specific YY1_
*    " fields without hard-coding nonconfirmed fields in SELECT.
*    " Once you confirm the field names, replace SELECT * with an
*    " explicit field list including those YY1_ fields for speed.
*    SELECT *
*      FROM i_deliverydocumentitem
*      FOR ALL ENTRIES IN @lt_sales_items
*      WHERE referencesddocument     = @lt_sales_items-salesdocument
*        AND referencesddocumentitem = @lt_sales_items-salesdocumentitem
*      INTO TABLE @DATA(lt_dlv).
*
*    " Parent delivery items are the source of total quantities.
*    " Batch-split child items are read separately to avoid counting
*    " a parent quantity AND the same quantity in its children.
*    DELETE lt_dlv WHERE higherlvlitmofbatspltitm IS NOT INITIAL.
*
*    SORT lt_dlv BY referencesddocument
*                   referencesddocumentitem
*                   deliverydocument
*                   deliverydocumentitem.
*
*    " Children may not have the sales-order reference fields filled,
*    " so fetch them by their explicit parent delivery item key.
*    DATA lt_batch_split TYPE SORTED TABLE OF ty_batch_split
*      WITH NON-UNIQUE KEY deliverydocument
*                          higherlvlitmofbatspltitm
*                          deliverydocumentitem.
*
*    IF lt_dlv IS NOT INITIAL.
*      SELECT deliverydocument,
*             higherlvlitmofbatspltitm,
*             deliverydocumentitem,
*             batch,
*             actualdeliveryquantity,
*             actualdeliveredqtyinbaseunit,
*             deliveryquantityunit,
*             baseunit,
*             deliverytobasequantitynmrtr,
*             deliverytobasequantitydnmntr
*        FROM i_deliverydocumentitem
*        FOR ALL ENTRIES IN @lt_dlv
*        WHERE deliverydocument = @lt_dlv-deliverydocument
*          AND higherlvlitmofbatspltitm = @lt_dlv-deliverydocumentitem
*        INTO TABLE @lt_batch_split.
*    ENDIF.
*
*    DATA lr_prod TYPE RANGE OF i_salesdocumentitem-product.
*    DATA lr_plnt TYPE RANGE OF i_salesdocumentitem-plant.
*
*    lr_prod = VALUE #(
*      FOR s IN lt_sales_items
*      ( sign = 'I' option = 'EQ' low = s-product ) ).
*    lr_plnt = VALUE #(
*      FOR s IN lt_sales_items
*      ( sign = 'I' option = 'EQ' low = s-plant ) ).
*
*    " Include changed delivery products/plants in stock/UoM reads.
*    LOOP AT lt_dlv INTO DATA(ls_delivery_range).
*      IF ls_delivery_range-product IS NOT INITIAL.
*        APPEND VALUE #(
*          sign = 'I' option = 'EQ'
*          low = ls_delivery_range-product ) TO lr_prod.
*      ENDIF.
*      IF ls_delivery_range-plant IS NOT INITIAL.
*        APPEND VALUE #(
*          sign = 'I' option = 'EQ'
*          low = ls_delivery_range-plant ) TO lr_plnt.
*      ENDIF.
*    ENDLOOP.
*
*    SORT lr_prod.
*    SORT lr_plnt.
*    DELETE ADJACENT DUPLICATES FROM lr_prod COMPARING ALL FIELDS.
*    DELETE ADJACENT DUPLICATES FROM lr_plnt COMPARING ALL FIELDS.
*
*    " Stock: quantity in material base unit.
*    SELECT product,
*           plant,
*           SUM( matlwrhsstkqtyinmatlbaseunit ) AS stock_qty
*      FROM i_stockquantitycurrentvalue_2( p_displaycurrency = 'INR' )
*      WITH PRIVILEGED ACCESS
*      WHERE product           IN @lr_prod
*        AND plant             IN @lr_plnt
*        AND valuationareatype = '3'
*      GROUP BY product, plant
*      INTO TABLE @DATA(lt_stock).
*    SORT lt_stock BY product plant.
*
*    " Product UoM: fallback for missing sales-document ratio;
*    " also used to convert available stock into BAG.
*    SELECT product,
*           alternativeunit,
*           baseunit,
*           quantitynumerator,
*           quantitydenominator
*      FROM i_productunitsofmeasure
*      WHERE product IN @lr_prod
*      INTO TABLE @DATA(lt_uom).
*    SORT lt_uom BY product alternativeunit.
*
*    " No global product/plant picking-status aggregation:
*    " batch quantities are calculated per actual delivery parent item.
*
*    SELECT businesspartner,
*           businesspartnerfullname
*      FROM i_businesspartner
*      FOR ALL ENTRIES IN @lt_sales_items
*      WHERE businesspartner = @lt_sales_items-soldtoparty
*      INTO TABLE @DATA(lt_bp).
*    SORT lt_bp BY businesspartner.
*
*    "============================================================
*    " 5. Build results
*    "============================================================
*    LOOP AT lt_sales_items INTO DATA(ls_si).
*
*      DATA lv_flag TYPE abap_boolean.
*      CLEAR lv_flag.
*
*      " Stock in base unit.
*      READ TABLE lt_stock INTO DATA(ls_stk)
*        WITH KEY product = ls_si-product
*                 plant   = ls_si-plant BINARY SEARCH.
*      DATA(lv_stock_qty) = COND #(
*        WHEN sy-subrc = 0 THEN ls_stk-stock_qty ELSE 0 ).
*
*      " BAG conversion: base -> BAG = base * denominator / numerator.
*      READ TABLE lt_uom INTO DATA(ls_bag)
*        WITH KEY product = ls_si-product
*                 alternativeunit = 'BAG' BINARY SEARCH.
*      DATA(lv_qty) = COND dmbtr(
*        WHEN sy-subrc = 0
*         AND ls_bag-quantitynumerator > 0
*         AND ls_bag-quantitydenominator > 0
*        THEN lv_stock_qty
*             * ls_bag-quantitydenominator
*             / ls_bag-quantitynumerator
*        ELSE 0 ).
*
*      " Product sales-UoM record used ONLY if sales-document
*      " conversion factors are not maintained/valid.
*      READ TABLE lt_uom INTO DATA(ls_uom)
*        WITH KEY product         = ls_si-product
*                 alternativeunit = ls_si-orderquantityunit
*        BINARY SEARCH.
*      IF sy-subrc <> 0.
*        CLEAR ls_uom.
*      ENDIF.
*
*      DATA lv_numerator   TYPE decfloat34.
*      DATA lv_denominator TYPE decfloat34.
*      CLEAR: lv_numerator, lv_denominator.
*
*      IF ls_si-ordertobasequantitynmrtr > 0
*         AND ls_si-ordertobasequantitydnmntr > 0.
*        " Primary: exact conversion stored on sales document.
*        lv_numerator = ls_si-ordertobasequantitynmrtr.
*        lv_denominator = ls_si-ordertobasequantitydnmntr.
*      ELSEIF ls_si-orderquantityunit = ls_si-baseunit
*         AND ls_si-baseunit IS NOT INITIAL.
*        " Same unit - one-to-one conversion.
*        lv_numerator = 1.
*        lv_denominator = 1.
*      ELSEIF ls_uom-quantitynumerator > 0
*         AND ls_uom-quantitydenominator > 0.
*        " Fallback: product master conversion.
*        lv_numerator = ls_uom-quantitynumerator.
*        lv_denominator = ls_uom-quantitydenominator.
*      ENDIF.
*
*      DATA(lv_base_unit) = ls_si-baseunit.
*      IF lv_base_unit IS INITIAL.
*        lv_base_unit = ls_uom-baseunit.
*      ENDIF.
*
*      DATA lv_orderqty_base TYPE zce_dispatch_sales-orderqtybase.
*      lv_orderqty_base = COND #(
*        WHEN lv_denominator > 0
*        THEN ls_si-orderquantity * lv_numerator / lv_denominator
*        ELSE ls_si-orderquantity ).
*
*      " With/without batch quantities are assigned to each delivery
*      " output row after the parent and split items are processed.
*
*      " Pending quantity: only parent delivery items are in lt_dlv,
*      " preventing batch-split child quantities being double-counted.
*      DATA lv_delivery_qty TYPE decfloat34.
*      CLEAR lv_delivery_qty.
*      LOOP AT lt_dlv INTO DATA(ls_dq)
*        WHERE referencesddocument     = ls_si-salesdocument
*          AND referencesddocumentitem = ls_si-salesdocumentitem.
*        lv_delivery_qty += ls_dq-actualdeliveryquantity.
*      ENDLOOP.
*
*      DATA(lv_pending_qty) =
*          CONV decfloat34( ls_si-orderquantity ) - lv_delivery_qty.
*      IF lv_pending_qty < 0.
*        lv_pending_qty = 0.
*      ENDIF.
*
*      DATA lv_pending_base TYPE zce_dispatch_sales-pendingqtybase.
*      lv_pending_base = COND #(
*        WHEN lv_denominator > 0
*        THEN lv_pending_qty * lv_numerator / lv_denominator
*        ELSE lv_pending_qty ).
*
*      READ TABLE lt_bp INTO DATA(ls_bp)
*        WITH KEY businesspartner = ls_si-soldtoparty BINARY SEARCH.
*      IF sy-subrc <> 0.
*        CLEAR ls_bp.
*      ENDIF.
*
*      DATA(ls_base) = VALUE zce_dispatch_sales(
*        salesorder       = ls_si-salesdocument
*        salesorderitem   = ls_si-salesdocumentitem
*        product          = ls_si-product
*        plant            = ls_si-plant
*        orderqty         = ls_si-orderquantity
*        orderqtybase     = lv_orderqty_base
*        ordersalesunit   = ls_si-orderquantityunit
*        orderbaseunit    = lv_base_unit
*        pcqty            = ls_si-confddelivqtyinorderqtyunit
*        color            = ls_si-yy1_color1_sdi
*        zsize            = ls_si-yy1_size1_sdi
*        availableqty     = lv_stock_qty
*        availableqtybg   = lv_qty
*        pendingqty       = lv_pending_qty
*        pendingqtybase   = lv_pending_base
*        pendingsalesunit = ls_si-orderquantityunit
*        pendingbaseunit  = lv_base_unit
*        dissalesunit     = ls_si-orderquantityunit
*        disbaseunit      = lv_base_unit
*        customer         = ls_si-soldtoparty
*        customername     = ls_bp-businesspartnerfullname
*        zwbsalesunit     = ls_si-orderquantityunit
*        zwbbaseunit      = lv_base_unit
*        zwobsalesunit    = ls_si-orderquantityunit
*        zwobbaseunit     = lv_base_unit
*        zunit            = ls_si-orderquantityunit ).
*
*      " Delivery grouping: one row per delivery + parent item.
*      " Prefer parent item attributes to batch-split child values.
*      CLEAR lt_dgrp.
*      LOOP AT lt_dlv INTO DATA(ls_d)
*        WHERE referencesddocument     = ls_si-salesdocument
*          AND referencesddocumentitem = ls_si-salesdocumentitem.
*
*        DATA(lv_parent) = COND #(
*          WHEN ls_d-higherlvlitmofbatspltitm IS NOT INITIAL
*          THEN ls_d-higherlvlitmofbatspltitm
*          ELSE ls_d-deliverydocumentitem ).
*
*        DATA(lv_attr_priority) = COND i(
*          WHEN ls_d-higherlvlitmofbatspltitm IS INITIAL
*          THEN 2 ELSE 1 ).
*
*        " Delivery first, sales order fallback.
*        DATA(lv_item_product) = ls_si-product.
*        DATA(lv_item_plant)   = ls_si-plant.
*        DATA(lv_item_size)    = ls_si-yy1_size1_sdi.
*        DATA(lv_item_color)   = ls_si-yy1_color1_sdi.
*        DATA(lv_item_sales_unit) = ls_si-orderquantityunit.
*        DATA(lv_item_base_unit)  = lv_base_unit.
*        DATA lv_size_priority  TYPE i.
*        DATA lv_color_priority TYPE i.
*        CLEAR: lv_size_priority, lv_color_priority.
*
*        IF ls_d-product IS NOT INITIAL.
*          lv_item_product = ls_d-product.
*        ENDIF.
*        IF ls_d-plant IS NOT INITIAL.
*          lv_item_plant = ls_d-plant.
*        ENDIF.
*
*        " Custom delivery attributes: dynamic to avoid activation
*        " errors when the customer's YY1_ field name differs.
*        ASSIGN COMPONENT gc_dlv_size_field
*          OF STRUCTURE ls_d TO FIELD-SYMBOL(<dlv_size>).
*        IF sy-subrc = 0.
*          IF <dlv_size> IS NOT INITIAL.
*            lv_item_size = <dlv_size>.
*            lv_size_priority = lv_attr_priority.
*          ENDIF.
*        ENDIF.
*
*        ASSIGN COMPONENT gc_dlv_color_field
*          OF STRUCTURE ls_d TO FIELD-SYMBOL(<dlv_color>).
*        IF sy-subrc = 0.
*          IF <dlv_color> IS NOT INITIAL.
*            lv_item_color = <dlv_color>.
*            lv_color_priority = lv_attr_priority.
*          ENDIF.
*        ENDIF.
*
*        ASSIGN COMPONENT 'DELIVERYQUANTITYUNIT'
*          OF STRUCTURE ls_d TO FIELD-SYMBOL(<dlv_qty_unit>).
*        IF sy-subrc = 0.
*          IF <dlv_qty_unit> IS NOT INITIAL.
*            lv_item_sales_unit = <dlv_qty_unit>.
*          ENDIF.
*        ENDIF.
*
*        ASSIGN COMPONENT 'BASEUNIT'
*          OF STRUCTURE ls_d TO FIELD-SYMBOL(<dlv_base_unit>).
*        IF sy-subrc = 0.
*          IF <dlv_base_unit> IS NOT INITIAL.
*            lv_item_base_unit = <dlv_base_unit>.
*          ENDIF.
*        ENDIF.
*
*        " PRIMARY: delivered base quantity in delivery CDS.
*        " FALLBACK: delivery ratio, then sales-document ratio.
*        DATA lv_line_base TYPE decfloat34.
*        CLEAR lv_line_base.
*        IF ls_d-actualdeliveredqtyinbaseunit IS NOT INITIAL
*           OR ls_d-actualdeliveryquantity IS INITIAL.
*          lv_line_base = ls_d-actualdeliveredqtyinbaseunit.
*        ELSEIF ls_d-deliverytobasequantitynmrtr > 0
*           AND ls_d-deliverytobasequantitydnmntr > 0.
*          lv_line_base = ls_d-actualdeliveryquantity
*            * ls_d-deliverytobasequantitynmrtr
*            / ls_d-deliverytobasequantitydnmntr.
*        ELSEIF lv_denominator > 0.
*          lv_line_base = ls_d-actualdeliveryquantity
*            * lv_numerator / lv_denominator.
*        ELSE.
*          lv_line_base = ls_d-actualdeliveryquantity.
*        ENDIF.
*
*        "==========================================================
*        " Batch allocation for ONE delivery parent item
*        "==========================================================
*        " Total = parent delivery quantity in base unit.
*        " Assigned = sum of child items containing Batch.
*        " If there are no split children, a batch on the parent
*        " itself means that the parent quantity is assigned.
*        DATA lv_assigned_base TYPE decfloat34.
*        DATA lv_has_splits TYPE abap_bool.
*        CLEAR lv_assigned_base.
*        lv_has_splits = abap_false.
*
*        LOOP AT lt_batch_split INTO DATA(ls_split)
*          WHERE deliverydocument = ls_d-deliverydocument
*            AND higherlvlitmofbatspltitm = ls_d-deliverydocumentitem.
*
*          lv_has_splits = abap_true.
*
*          IF ls_split-batch IS INITIAL.
*            CONTINUE.
*          ENDIF.
*
*          DATA lv_split_base TYPE decfloat34.
*          CLEAR lv_split_base.
*          IF ls_split-actualdeliveredqtyinbaseunit IS NOT INITIAL
*             OR ls_split-actualdeliveryquantity IS INITIAL.
*            lv_split_base = ls_split-actualdeliveredqtyinbaseunit.
*          ELSEIF ls_split-deliverytobasequantitynmrtr > 0
*             AND ls_split-deliverytobasequantitydnmntr > 0.
*            lv_split_base = ls_split-actualdeliveryquantity
*              * ls_split-deliverytobasequantitynmrtr
*              / ls_split-deliverytobasequantitydnmntr.
*          ELSEIF ls_split-deliveryquantityunit = ls_split-baseunit.
*            lv_split_base = ls_split-actualdeliveryquantity.
*          ELSEIF ls_split-deliveryquantityunit = ls_si-orderquantityunit
*             AND lv_item_product = ls_si-product
*             AND lv_denominator > 0.
*            lv_split_base = ls_split-actualdeliveryquantity
*              * lv_numerator / lv_denominator.
*          ENDIF.
*
*          lv_assigned_base += lv_split_base.
*        ENDLOOP.
*
*        IF lv_has_splits = abap_false AND ls_d-batch IS NOT INITIAL.
*          lv_assigned_base = lv_line_base.
*        ENDIF.
*
*        " Protect against inconsistencies / rounding differences.
*        IF lv_assigned_base < 0.
*          lv_assigned_base = 0.
*        ENDIF.
*        IF lv_assigned_base > lv_line_base.
*          lv_assigned_base = lv_line_base.
*        ENDIF.
*
*        DATA(lv_unassigned_base) = lv_line_base - lv_assigned_base.
*
*        " Convert base quantity to the API sales unit (e.g. BAG).
*        " IMPORTANT: when delivery uses the same sales UoM, use
*        " its own actual quantity as the source. This respects
*        " delivery changes to the order's conversion ratio.
*        DATA lv_batch_num TYPE decfloat34.
*        DATA lv_batch_den TYPE decfloat34.
*        CLEAR: lv_batch_num, lv_batch_den.
*
*        DATA lv_with_batch_qty TYPE decfloat34.
*        DATA lv_without_batch_qty TYPE decfloat34.
*        CLEAR: lv_with_batch_qty, lv_without_batch_qty.
*
*        IF ls_d-deliveryquantityunit = ls_si-orderquantityunit
*           AND lv_line_base > 0.
*          lv_with_batch_qty = ls_d-actualdeliveryquantity
*            * lv_assigned_base / lv_line_base.
*          lv_without_batch_qty = ls_d-actualdeliveryquantity
*            * lv_unassigned_base / lv_line_base.
*        ELSE.
*          " Delivery UoM differs from report UoM: convert using
*          " the delivered product's unit of measure when available.
*          READ TABLE lt_uom INTO DATA(ls_batch_uom)
*            WITH KEY product = lv_item_product
*                     alternativeunit = ls_si-orderquantityunit
*            BINARY SEARCH.
*
*          IF sy-subrc = 0
*             AND ls_batch_uom-quantitynumerator > 0
*             AND ls_batch_uom-quantitydenominator > 0.
*            lv_batch_num = ls_batch_uom-quantitynumerator.
*            lv_batch_den = ls_batch_uom-quantitydenominator.
*          ELSEIF lv_item_product = ls_si-product
*             AND lv_numerator > 0 AND lv_denominator > 0.
*            " Fallback to sales document only for same product.
*            lv_batch_num = lv_numerator.
*            lv_batch_den = lv_denominator.
*          ELSEIF ls_si-orderquantityunit = lv_item_base_unit.
*            lv_batch_num = 1.
*            lv_batch_den = 1.
*          ENDIF.
*
*          IF lv_batch_num > 0 AND lv_batch_den > 0.
*            lv_with_batch_qty = lv_assigned_base
*              * lv_batch_den / lv_batch_num.
*            lv_without_batch_qty = lv_unassigned_base
*              * lv_batch_den / lv_batch_num.
*          ENDIF.
*        ENDIF.
*
*        READ TABLE lt_dgrp ASSIGNING FIELD-SYMBOL(<g>)
*          WITH KEY delivery   = ls_d-deliverydocument
*                   parentitem = lv_parent.
*        IF sy-subrc = 0.
*          <g>-disqty      += ls_d-actualdeliveryquantity.
*          <g>-disqty_base += lv_line_base.
*          <g>-with_batch_qty     += lv_with_batch_qty.
*          <g>-with_batch_base    += lv_assigned_base.
*          <g>-without_batch_qty  += lv_without_batch_qty.
*          <g>-without_batch_base += lv_unassigned_base.
*          IF ls_d-pickingstatus = 'C'.
*            <g>-pstatus = 'C'.
*          ENDIF.
*          IF ls_d-goodsmovementstatus = 'C'.
*            <g>-goods = 'C'.
*          ENDIF.
*
*          " Parent item wins for product, plant and units.
*          IF lv_attr_priority > <g>-attr_priority.
*            <g>-product        = lv_item_product.
*            <g>-plant          = lv_item_plant.
*            <g>-dis_sales_unit = lv_item_sales_unit.
*            <g>-dis_base_unit  = lv_item_base_unit.
*            <g>-attr_priority  = lv_attr_priority.
*          ENDIF.
*
*          " Prefer any actual delivery value over sales fallback;
*          " for differing parent/child values prefer the parent.
*          IF lv_size_priority > <g>-size_priority.
*            <g>-zsize = lv_item_size.
*            <g>-size_priority = lv_size_priority.
*          ENDIF.
*          IF lv_color_priority > <g>-color_priority.
*            <g>-color = lv_item_color.
*            <g>-color_priority = lv_color_priority.
*          ENDIF.
*
*        ELSE.
*          INSERT VALUE #(
*            delivery       = ls_d-deliverydocument
*            parentitem     = lv_parent
*            disqty         = ls_d-actualdeliveryquantity
*            disqty_base    = lv_line_base
*            with_batch_qty = lv_with_batch_qty
*            with_batch_base = lv_assigned_base
*            without_batch_qty  = lv_without_batch_qty
*            without_batch_base = lv_unassigned_base
*            pstatus        = ls_d-pickingstatus
*            goods          = ls_d-goodsmovementstatus
*            product        = lv_item_product
*            plant          = lv_item_plant
*            zsize          = lv_item_size
*            color          = lv_item_color
*            dis_sales_unit = lv_item_sales_unit
*            dis_base_unit  = lv_item_base_unit
*            attr_priority  = lv_attr_priority
*            size_priority  = lv_size_priority
*            color_priority = lv_color_priority
*          ) INTO TABLE lt_dgrp.
*        ENDIF.
*      ENDLOOP.
*
*      " One row per delivery + parent item, with delivery values.
*      LOOP AT lt_dgrp INTO DATA(ls_g).
*        DATA(ls_delivery_result) = ls_base.
*        ls_delivery_result-product       = ls_g-product.
*        ls_delivery_result-plant         = ls_g-plant.
*        ls_delivery_result-zsize         = ls_g-zsize.
*        ls_delivery_result-color         = ls_g-color.
*        ls_delivery_result-dissalesunit  = ls_g-dis_sales_unit.
*        ls_delivery_result-disbaseunit   = ls_g-dis_base_unit.
*        ls_delivery_result-zunit         = ls_g-dis_sales_unit.
*
*        " With Batch / Without Batch: same delivery + parent item.
*        " No reliance on picking status, no cross-order totals.
*        ls_delivery_result-zwbqty       = ls_g-with_batch_qty.
*        ls_delivery_result-zwbqtybase   = ls_g-with_batch_base.
*        ls_delivery_result-zwobqty      = ls_g-without_batch_qty.
*        ls_delivery_result-zwobqtybase  = ls_g-without_batch_base.
*        ls_delivery_result-zwbsalesunit = ls_si-orderquantityunit.
*        ls_delivery_result-zwobsalesunit = ls_si-orderquantityunit.
*        ls_delivery_result-zwbbaseunit  = ls_g-dis_base_unit.
*        ls_delivery_result-zwobbaseunit = ls_g-dis_base_unit.
*
*        " Stock must match the delivered product/plant if changed.
*        READ TABLE lt_stock INTO DATA(ls_dlv_stock)
*          WITH KEY product = ls_g-product
*                   plant   = ls_g-plant BINARY SEARCH.
*        DATA(lv_delivery_stock) = COND #(
*          WHEN sy-subrc = 0 THEN ls_dlv_stock-stock_qty ELSE 0 ).
*        ls_delivery_result-availableqty = lv_delivery_stock.
*
*        READ TABLE lt_uom INTO DATA(ls_dlv_bag)
*          WITH KEY product = ls_g-product
*                   alternativeunit = 'BAG' BINARY SEARCH.
*        IF sy-subrc = 0
*           AND ls_dlv_bag-quantitynumerator > 0
*           AND ls_dlv_bag-quantitydenominator > 0.
*          ls_delivery_result-availableqtybg =
*            lv_delivery_stock * ls_dlv_bag-quantitydenominator
*                              / ls_dlv_bag-quantitynumerator.
*        ELSE.
*          CLEAR ls_delivery_result-availableqtybg.
*        ENDIF.
*
*        APPEND VALUE #(
*          BASE ls_delivery_result
*          disqty       = ls_g-disqty
*          disqtybase   = ls_g-disqty_base
*          zqty         = ls_g-disqty
*          delivery     = ls_g-delivery
*          deliveryitem = ls_g-parentitem
*          pstatus      = ls_g-pstatus
*          goods        = ls_g-goods ) TO lt_result.
*        lv_flag = abap_true.
*      ENDLOOP.
*
*      " Pending balance row without delivery.
*      IF lv_flag = abap_true AND lv_pending_qty <> 0.
*        APPEND VALUE #(
*          BASE ls_base
*          pendingqty = lv_pending_qty ) TO lt_result.
*      ENDIF.
*
*      " Order has no delivery items.
*      IF lv_flag = abap_false.
*        APPEND VALUE #(
*          BASE ls_base
*          delivery     = ''
*          deliveryitem = '' ) TO lt_result.
*      ENDIF.
*    ENDLOOP.
*
*    "============================================================
*    " 6. Final filters
*    "============================================================
*    SORT lt_result BY salesorder salesorderitem ASCENDING.
*    IF lr_del IS NOT INITIAL.
*      DELETE lt_result WHERE delivery NOT IN lr_del.
*    ENDIF.
*    IF lr_pstatus IS NOT INITIAL.
*      DELETE lt_result WHERE pstatus NOT IN lr_pstatus.
*    ENDIF.
*    IF lr_goods IS NOT INITIAL.
*      DELETE lt_result WHERE goods NOT IN lr_goods.
*    ENDIF.
*
*    "============================================================
*    " 7. RAP pagination and response
*    "============================================================
*    DATA(lv_top)  = io_request->get_paging( )->get_page_size( ).
*    DATA(lv_skip) = io_request->get_paging( )->get_offset( ).
*
*    IF lv_top < 0.
*      lv_top = lines( lt_result ).
*    ENDIF.
*
*    IF io_request->is_data_requested( ).
*      DATA(lv_index) = 0.
*      LOOP AT lt_result INTO DATA(ls_pg).
*        lv_index += 1.
*        IF lv_index > lv_skip AND lv_index <= lv_skip + lv_top.
*          APPEND ls_pg TO lt_paged.
*        ENDIF.
*      ENDLOOP.
*
*      io_response->set_data( lt_paged ).
*    ENDIF.
*
*    IF io_request->is_total_numb_of_rec_requested( ).
*      io_response->set_total_number_of_records(
*        CONV int8( lines( lt_result ) ) ).
*    ENDIF.
*  ENDMETHOD.
*ENDCLASS.
*
*
*
**CLASS zcl_sales DEFINITION
**  PUBLIC
**  FINAL
**  CREATE PUBLIC .
**
**  PUBLIC SECTION.
**    INTERFACES if_rap_query_provider.
**  PROTECTED SECTION.
**  PRIVATE SECTION.
**    TYPES: BEGIN OF ty_dgrp,
**             delivery   TYPE zce_dispatch_sales-delivery,
**             parentitem TYPE i_deliverydocumentitem-deliverydocumentitem,
**             disqty     TYPE zce_dispatch_sales-disqty,
**             pstatus    TYPE zce_dispatch_sales-pstatus,
**             goods      TYPE zce_dispatch_sales-goods,
**           END OF ty_dgrp.
**ENDCLASS.
**
**
**
**CLASS ZCL_SALES IMPLEMENTATION.
**
**
**  METHOD if_rap_query_provider~select.
**
**    DATA lt_result TYPE STANDARD TABLE OF zce_dispatch_sales.
**    DATA lt_paged  TYPE STANDARD TABLE OF zce_dispatch_sales.
**    DATA lt_dgrp   TYPE SORTED TABLE OF ty_dgrp WITH UNIQUE KEY delivery parentitem.
**
** DATA(lt_filter_cond) = io_request->get_filter( )->get_as_ranges( ).
**
**
**
**
**    DATA(lr_sales_order) = VALUE #( lt_filter_cond[ name = 'SALESORDER' ]-range OPTIONAL ).
**    DATA(lr_sales_item)  = VALUE #( lt_filter_cond[ name = 'SALESORDERITEM' ]-range OPTIONAL ).
**    DATA(lr_product)     = VALUE #( lt_filter_cond[ name = 'PRODUCT' ]-range OPTIONAL ).
**    DATA(lr_plant)       = VALUE #( lt_filter_cond[ name = 'PLANT' ]-range OPTIONAL ).
**    DATA(lr_customer)    = VALUE #( lt_filter_cond[ name = 'CUSTOMER' ]-range OPTIONAL ).
**    DATA(lr_pstatus)     = VALUE #( lt_filter_cond[ name = 'PSTATUS' ]-range OPTIONAL ).
**    DATA(lr_goods)       = VALUE #( lt_filter_cond[ name = 'GOODS' ]-range OPTIONAL ).
**    DATA(lr_del)         = VALUE #( lt_filter_cond[ name = 'DELIVERY' ]-range OPTIONAL ).
**
**    DATA lv_wob TYPE p LENGTH 8 DECIMALS 3.   " gms<>C & pick<>C
**    DATA lv_wb  TYPE p LENGTH 8 DECIMALS 3.   " gms<>C & pick =C
**    DATA lv_wb_base  TYPE p LENGTH 8 DECIMALS 3.   " NEW
**    DATA lv_wob_base TYPE p LENGTH 8 DECIMALS 3.   " NEW
**    "============================================================
**    " 1. Base: sales items
**    "============================================================
***    SELECT salesdocument, salesdocumentitem, product, plant,
***           orderquantity, orderquantityunit,
***           yy1_brand_n1_sdi, yy1_size1_sdi, yy1_color1_sdi,
***           soldtoparty, confddelivqtyinorderqtyunit
***      FROM i_salesdocumentitem
***      WHERE salesdocument     IN @lr_sales_order
***        AND salesdocumentitem IN @lr_sales_item
***        AND product           IN @lr_product
***        AND plant             IN @lr_plant
***        AND soldtoparty       IN @lr_customer
***      INTO TABLE @DATA(lt_sales_items).
**    SELECT salesdocument, salesdocumentitem, product, plant,
**           orderquantity, orderquantityunit,
**           yy1_brand_n1_sdi, yy1_size1_sdi, yy1_color1_sdi,
**           soldtoparty, confddelivqtyinorderqtyunit
**      FROM i_salesdocumentitem
**      WHERE salesdocument     IN @lr_sales_order
**        AND salesdocumentitem IN @lr_sales_item
**        AND product           IN @lr_product
**        AND plant             IN @lr_plant
**        AND soldtoparty       IN @lr_customer
**        AND salesorganization <> '1000'
**      INTO TABLE @DATA(lt_sales_items).
**
**    IF lt_sales_items IS INITIAL.
**      RETURN.
**    ENDIF.
**
**    "============================================================
**    " 2. Bulk master/transaction data (NO selects in loops)
**    "============================================================
**    " 2a. Delivery items that reference these SO items (standard CDS)
**    SELECT deliverydocument, deliverydocumentitem, higherlvlitmofbatspltitm,
**           referencesddocument, referencesddocumentitem,
**           actualdeliveryquantity, pickingstatus, goodsmovementstatus
**      FROM i_deliverydocumentitem
**      FOR ALL ENTRIES IN @lt_sales_items
**      WHERE referencesddocument     = @lt_sales_items-salesdocument
**        AND referencesddocumentitem = @lt_sales_items-salesdocumentitem
**      INTO TABLE @DATA(lt_dlv).
**    SORT lt_dlv BY referencesddocument referencesddocumentitem.
**
**    " ranges for stock / delivery-sum selects
**    DATA lr_prod TYPE RANGE OF i_salesdocumentitem-product.
**    DATA lr_plnt TYPE RANGE OF i_salesdocumentitem-plant.
**    lr_prod = VALUE #( FOR s IN lt_sales_items ( sign = 'I' option = 'EQ' low = s-product ) ).
**    lr_plnt = VALUE #( FOR s IN lt_sales_items ( sign = 'I' option = 'EQ' low = s-plant ) ).
**    SORT: lr_prod, lr_plnt.
**    DELETE ADJACENT DUPLICATES FROM lr_prod COMPARING ALL FIELDS.
**    DELETE ADJACENT DUPLICATES FROM lr_plnt COMPARING ALL FIELDS.
**
**    " 2b. Stock per product + plant
**    SELECT product, plant,
**           SUM( matlwrhsstkqtyinmatlbaseunit ) AS stock_qty
**      FROM i_stockquantitycurrentvalue_2( p_displaycurrency = 'INR' )
**      WITH PRIVILEGED ACCESS
**      WHERE product           IN @lr_prod
**        AND plant             IN @lr_plnt
**        AND valuationareatype = '3'
**      GROUP BY product, plant
**      INTO TABLE @DATA(lt_stock).
**    SORT lt_stock BY product plant.
**
**    " 2c. UoM rows (BAG + sales unit)
**    SELECT product, alternativeunit, baseunit,
**           quantitynumerator, quantitydenominator
**      FROM i_productunitsofmeasure
**      FOR ALL ENTRIES IN @lt_sales_items
**      WHERE product = @lt_sales_items-product
**      INTO TABLE @DATA(lt_uom).
**    SORT lt_uom BY product alternativeunit.
**
**    " 2d. Delivery qty grouped by product/plant/status (zwbqty / zwobqty)
**    SELECT product, plant, pickingstatus, goodsmovementstatus,
**       SUM( actualdeliveryquantity )       AS qty,
**       SUM( actualdeliveredqtyinbaseunit ) AS qty_base
**  FROM i_deliverydocumentitem AS di
**  WHERE product IN @lr_prod
**    AND plant   IN @lr_plnt
**    AND EXISTS ( SELECT salesdocument
**                   FROM i_salesdocument AS so
**                  WHERE so~salesdocument    = di~referencesddocument
**                    AND so~salesorganization <> '1000' )
**  GROUP BY product, plant, pickingstatus, goodsmovementstatus
**  INTO TABLE @DATA(lt_delsum).
**    SORT lt_delsum BY product plant.
**
**    " 2e. Customer names
**    SELECT businesspartner, businesspartnerfullname
**      FROM i_businesspartner
**      FOR ALL ENTRIES IN @lt_sales_items
**      WHERE businesspartner = @lt_sales_items-soldtoparty
**      INTO TABLE @DATA(lt_bp).
**    SORT lt_bp BY businesspartner.
**
**    "============================================================
**    " 3. Build result (lookups only, no DB)
**    "============================================================
**    LOOP AT lt_sales_items INTO DATA(ls_si).
**
**      DATA lv_flag TYPE abap_boolean.
**      CLEAR lv_flag.
**
**      " --- stock ---
**      READ TABLE lt_stock INTO DATA(ls_stk)
**           WITH KEY product = ls_si-product plant = ls_si-plant BINARY SEARCH.
**      DATA(lv_stock_qty) = COND #( WHEN sy-subrc = 0 THEN ls_stk-stock_qty ELSE 0 ).
**
**      " --- BAG qty ---
**      READ TABLE lt_uom INTO DATA(ls_bag)
**           WITH KEY product = ls_si-product alternativeunit = 'BAG' BINARY SEARCH.
**      DATA(lv_qty) = COND dmbtr(
**        WHEN sy-subrc = 0 AND ls_bag-quantitynumerator IS NOT INITIAL
**        THEN lv_stock_qty / ls_bag-quantitynumerator ELSE 0 ).
**
**      " --- sales -> base UoM factor ---
**      READ TABLE lt_uom INTO DATA(ls_uom)
**           WITH KEY product = ls_si-product
**                    alternativeunit = ls_si-orderquantityunit BINARY SEARCH.
**      IF sy-subrc <> 0.
**        CLEAR ls_uom.
**      ENDIF.
**
**      DATA lv_orderqty_base TYPE zce_dispatch_sales-orderqtybase.
**      lv_orderqty_base = COND #(
**        WHEN ls_uom-quantitydenominator IS NOT INITIAL
**        THEN ls_si-orderquantity * ls_uom-quantitynumerator / ls_uom-quantitydenominator
**        ELSE ls_si-orderquantity ).
**
**      " --- delivery status sums (zwbqty / zwobqty) ---
****      CLEAR: lv_wob, lv_wb.
****      LOOP AT lt_delsum INTO DATA(ls_ds)
****        WHERE product = ls_si-product AND plant = ls_si-plant.
****        CHECK ls_ds-goodsmovementstatus <> 'C'.
****        IF ls_ds-pickingstatus = 'C'.
****          lv_wb  += ls_ds-qty.
****        ELSE.
****          lv_wob += ls_ds-qty.
****        ENDIF.
****      ENDLOOP.
**      CLEAR: lv_wob, lv_wb, lv_wb_base, lv_wob_base.
**      LOOP AT lt_delsum INTO DATA(ls_ds)
**        WHERE product = ls_si-product AND plant = ls_si-plant.
**        CHECK ls_ds-goodsmovementstatus <> 'C'.
**        IF ls_ds-pickingstatus = 'C'.
**          lv_wb       += ls_ds-qty.
**          lv_wb_base  += ls_ds-qty_base.
**        ELSE.
**          lv_wob      += ls_ds-qty.
**          lv_wob_base += ls_ds-qty_base.
**        ENDIF.
**      ENDLOOP.
**
***      CLEAR: lv_wb_base, lv_wob_base.
***      lv_wb_base = COND #(
***        WHEN ls_uom-quantitydenominator IS NOT INITIAL
***        THEN lv_wb  * ls_uom-quantitynumerator / ls_uom-quantitydenominator
***        ELSE lv_wb ).
***      lv_wob_base = COND #(
***        WHEN ls_uom-quantitydenominator IS NOT INITIAL
***        THEN lv_wob * ls_uom-quantitynumerator / ls_uom-quantitydenominator
***        ELSE lv_wob ).
**
**      " --- delivered qty & pending ---
**      DATA lv_delivery_qty TYPE decfloat34.
**      CLEAR lv_delivery_qty.
**      LOOP AT lt_dlv INTO DATA(ls_dq)
**        WHERE referencesddocument     = ls_si-salesdocument
**          AND referencesddocumentitem = ls_si-salesdocumentitem.
**        lv_delivery_qty += ls_dq-actualdeliveryquantity.
**      ENDLOOP.
**      DATA(lv_pending_qty) = CONV decfloat34( ls_si-orderquantity ) - lv_delivery_qty.
**      IF lv_pending_qty < 0.
**        lv_pending_qty = 0.
**      ENDIF.
**
**      DATA lv_pending_base TYPE zce_dispatch_sales-pendingqtybase.
**      lv_pending_base = COND #(
**        WHEN ls_uom-quantitydenominator IS NOT INITIAL
**        THEN lv_pending_qty * ls_uom-quantitynumerator / ls_uom-quantitydenominator
**        ELSE lv_pending_qty ).
**
**      " --- customer name ---
**      READ TABLE lt_bp INTO DATA(ls_bp)
**           WITH KEY businesspartner = ls_si-soldtoparty BINARY SEARCH.
**
**      " --- common part of a result row (template) ---
**      DATA(ls_base) = VALUE zce_dispatch_sales(
**        salesorder     = ls_si-salesdocument
**        salesorderitem = ls_si-salesdocumentitem
**        product        = ls_si-product
**        plant          = ls_si-plant
**        orderqty       = ls_si-orderquantity
**        orderqtybase   = lv_orderqty_base
**        ordersalesunit = ls_si-orderquantityunit
**        orderbaseunit  = ls_uom-baseunit
**        pcqty          = ls_si-confddelivqtyinorderqtyunit
**        color          = ls_si-yy1_color1_sdi
**        zsize          = ls_si-yy1_size1_sdi
**        availableqty   = lv_stock_qty
**        availableqtybg = lv_qty
**        pendingqty     = lv_pending_qty
**        pendingqtybase   = lv_pending_base
**        pendingsalesunit = ls_si-orderquantityunit
**        pendingbaseunit  = ls_uom-baseunit
**        dissalesunit   = ls_si-orderquantityunit
**        disbaseunit    = ls_uom-baseunit
**        customer       = ls_si-soldtoparty
**        customername   = ls_bp-businesspartnerfullname
**        zwbqty         = lv_wb
**        zwbqtybase     = lv_wb_base
**        zwbsalesunit   = ls_si-orderquantityunit
**        zwbbaseunit    = ls_uom-baseunit
**        zwobqty        = lv_wob
**        zwobqtybase    = lv_wob_base
**        zwobsalesunit  = ls_si-orderquantityunit
**        zwobbaseunit   = ls_uom-baseunit
**        zunit          = ls_si-orderquantityunit ).
**
**      " --- club delivery items by delivery + PARENT item (batch splits rolled up) ---
**      CLEAR lt_dgrp.
**      LOOP AT lt_dlv INTO DATA(ls_d)
**        WHERE referencesddocument     = ls_si-salesdocument
**          AND referencesddocumentitem = ls_si-salesdocumentitem.
**
**        " parent item: HigherLevelItem if this is a batch split, else own item
**        DATA(lv_parent) = COND #( WHEN ls_d-higherlvlitmofbatspltitm IS NOT INITIAL
**                                  THEN ls_d-higherlvlitmofbatspltitm
**                                  ELSE ls_d-deliverydocumentitem ).
**
**        READ TABLE lt_dgrp ASSIGNING FIELD-SYMBOL(<g>)
**             WITH KEY delivery = ls_d-deliverydocument parentitem = lv_parent.
**        IF sy-subrc = 0.
**          <g>-disqty += ls_d-actualdeliveryquantity.
**          IF ls_d-pickingstatus       = 'C'. <g>-pstatus = 'C'. ENDIF.
**          IF ls_d-goodsmovementstatus = 'C'. <g>-goods   = 'C'. ENDIF.
**        ELSE.
**          INSERT VALUE #( delivery   = ls_d-deliverydocument
**                          parentitem = lv_parent
**                          disqty     = ls_d-actualdeliveryquantity
**                          pstatus    = ls_d-pickingstatus
**                          goods      = ls_d-goodsmovementstatus ) INTO TABLE lt_dgrp.
**        ENDIF.
**      ENDLOOP.
**
**      " --- one result row per (delivery + parent item) ---
**      LOOP AT lt_dgrp INTO DATA(ls_g).
**
**        DATA(lv_disqty) = ls_g-disqty.
**
**        DATA lv_disqty_base TYPE zce_dispatch_sales-disqtybase.
**        lv_disqty_base = COND #(
**          WHEN ls_uom-quantitydenominator IS NOT INITIAL
**          THEN lv_disqty * ls_uom-quantitynumerator / ls_uom-quantitydenominator
**          ELSE lv_disqty ).
**
**        APPEND VALUE #( BASE ls_base
**          disqty       = lv_disqty
**          disqtybase   = lv_disqty_base
**          zqty         = lv_disqty
**          delivery     = ls_g-delivery
**          deliveryitem = ls_g-parentitem
**          pstatus      = ls_g-pstatus
**          goods        = ls_g-goods ) TO lt_result.
**        lv_flag = abap_true.
**      ENDLOOP.
**
**      " --- pending-balance row ---
**      IF lv_flag = abap_true AND lv_pending_qty <> 0.
**        APPEND VALUE #( BASE ls_base pendingqty = lv_pending_qty ) TO lt_result.
**      ENDIF.
**
**      " --- no-delivery row ---
**      IF lv_flag = abap_false.
**        APPEND VALUE #( BASE ls_base
**          delivery     = ''
**          deliveryitem = '' ) TO lt_result.
**      ENDIF.
**
**    ENDLOOP.
**
**    "============================================================
**    " 4. Sort / filter / page
**    "============================================================
**    SORT lt_result BY salesorder salesorderitem ASCENDING.
**
**    IF lr_del     IS NOT INITIAL. DELETE lt_result WHERE delivery NOT IN lr_del.     ENDIF.
**    IF lr_pstatus IS NOT INITIAL. DELETE lt_result WHERE pstatus  NOT IN lr_pstatus. ENDIF.
**    IF lr_goods   IS NOT INITIAL. DELETE lt_result WHERE goods    NOT IN lr_goods.   ENDIF.
**
**    DATA(lv_top)  = io_request->get_paging( )->get_page_size( ).
**    DATA(lv_skip) = io_request->get_paging( )->get_offset( ).
**    IF lv_top < 0.
**      lv_top = lines( lt_result ).
**    ENDIF.
**
***    IF io_request->is_data_requested( ).
***      lt_paged = VALUE #( FOR i = lv_skip + 1 THEN i + 1
***                          UNTIL i > lv_skip + lv_top OR i > lines( lt_result )
***                          ( lt_result[ i ] ) ).
***      io_response->set_data( lt_paged ).
***    ENDIF.
**    IF io_request->is_data_requested( ).
**      DATA(lv_index) = 0.
**      LOOP AT lt_result INTO DATA(ls_pg).
**        lv_index += 1.
**        IF lv_index > lv_skip AND lv_index <= lv_skip + lv_top.
**          APPEND ls_pg TO lt_paged.
**        ENDIF.
**      ENDLOOP.
**      io_response->set_data( lt_paged ).
**    ENDIF.
**
**    IF io_request->is_total_numb_of_rec_requested( ).
**      io_response->set_total_number_of_records( CONV int8( lines( lt_result ) ) ).
**    ENDIF.
**
**  ENDMETHOD.
**ENDCLASS.


**commented on 02.12.2206 c-dex


CLASS zcl_sales DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_rap_query_provider.

  PROTECTED SECTION.

  PRIVATE SECTION.
    " IMPORTANT: Verify these names in I_DeliveryDocumentItem in ADT.
    " Replace them if your Shipping: Delivery Item fields have
    " different published component names.
    CONSTANTS gc_dlv_size_field  TYPE string VALUE 'YY1_SIZE1_DLI'.
    CONSTANTS gc_dlv_color_field TYPE string VALUE 'YY1_COLOR1_DLI'.


ENDCLASS.



CLASS ZCL_SALES IMPLEMENTATION.


  METHOD if_rap_query_provider~select.

    DATA lt_result TYPE STANDARD TABLE OF zce_dispatch_sales.
    DATA lt_paged  TYPE STANDARD TABLE OF zce_dispatch_sales.

    "============================================================
    " 1. OData filters
    "============================================================
    DATA(lt_filter_cond) = io_request->get_filter( )->get_as_ranges( ).

    DATA(lr_sales_order) = VALUE #(
      lt_filter_cond[ name = 'SALESORDER' ]-range OPTIONAL ).
    DATA(lr_sales_item) = VALUE #(
      lt_filter_cond[ name = 'SALESORDERITEM' ]-range OPTIONAL ).
    DATA(lr_product) = VALUE #(
      lt_filter_cond[ name = 'PRODUCT' ]-range OPTIONAL ).
    DATA(lr_plant) = VALUE #(
      lt_filter_cond[ name = 'PLANT' ]-range OPTIONAL ).
    DATA(lr_customer) = VALUE #(
      lt_filter_cond[ name = 'CUSTOMER' ]-range OPTIONAL ).
    DATA(lr_pstatus) = VALUE #(
      lt_filter_cond[ name = 'PSTATUS' ]-range OPTIONAL ).
    DATA(lr_goods) = VALUE #(
      lt_filter_cond[ name = 'GOODS' ]-range OPTIONAL ).
    DATA(lr_delivery_item) = VALUE #(
      lt_filter_cond[ name = 'DELIVERYITEM' ]-range OPTIONAL ).
    DATA(lr_del) = VALUE #(
      lt_filter_cond[ name = 'DELIVERY' ]-range OPTIONAL ).

    "============================================================
    " 2. Delivery filter preprocessing
    "============================================================
    " Resolve delivery -> sales document ONLY when all the
    " conditions specify real delivery numbers (inclusive EQ).
    " For DELIVERY EQ '' or exclusion filters, do not prefilter.
    DATA lv_specific_delivery TYPE abap_bool VALUE abap_false.

    IF lr_del IS NOT INITIAL.
      lv_specific_delivery = abap_true.
      LOOP AT lr_del INTO DATA(ls_del_filter).
        IF ls_del_filter-sign <> 'I'
           OR ls_del_filter-option <> 'EQ'
           OR ls_del_filter-low IS INITIAL.
          lv_specific_delivery = abap_false.
          EXIT.
        ENDIF.
      ENDLOOP.
    ENDIF.

    DATA lr_so_from_del TYPE RANGE OF
      i_salesdocumentitem-salesdocument.

    IF lv_specific_delivery = abap_true.
      SELECT referencesddocument
        FROM i_deliverydocumentitem
        WHERE deliverydocument IN @lr_del
        INTO TABLE @DATA(lt_del_ref).

      IF lt_del_ref IS INITIAL.
        IF io_request->is_data_requested( ).
          io_response->set_data( lt_result ).
        ENDIF.
        IF io_request->is_total_numb_of_rec_requested( ).
          io_response->set_total_number_of_records( 0 ).
        ENDIF.
        RETURN.
      ENDIF.

      lr_so_from_del = VALUE #(
        FOR d IN lt_del_ref
        ( sign = 'I' option = 'EQ'
          low = d-referencesddocument ) ).
      SORT lr_so_from_del.
      DELETE ADJACENT DUPLICATES FROM lr_so_from_del
        COMPARING ALL FIELDS.
    ENDIF.

    "============================================================
    " 3. Base sales document items
    "============================================================
    " Use the sales document's OWN base unit and conversion ratio.
    SELECT salesdocument,
           salesdocumentitem,
           product,
           plant,
           orderquantity,
           orderquantityunit,
           baseunit,
           ordertobasequantitynmrtr,
           ordertobasequantitydnmntr,
           yy1_brand_n1_sdi,
           yy1_size1_sdi,
           yy1_color1_sdi,
           soldtoparty,
           salesorganization,
           confddelivqtyinorderqtyunit
      FROM i_salesdocumentitem
      WHERE salesdocument     IN @lr_sales_order
        AND salesdocument     IN @lr_so_from_del
        AND salesdocumentitem IN @lr_sales_item
        AND product           IN @lr_product
        AND plant             IN @lr_plant
        AND soldtoparty       IN @lr_customer
        AND salesorganization <> '1000'
      INTO TABLE @DATA(lt_sales_items).

    IF lt_sales_items IS INITIAL.
      IF io_request->is_data_requested( ).
        io_response->set_data( lt_result ).
      ENDIF.
      IF io_request->is_total_numb_of_rec_requested( ).
        io_response->set_total_number_of_records( 0 ).
      ENDIF.
      RETURN.
    ENDIF.

    "============================================================
    " 4. Bulk data selection
    "============================================================
    " Full delivery row is needed to read customer-specific YY1_
    " fields without hard-coding nonconfirmed fields in SELECT.
    " Once you confirm the field names, replace SELECT * with an
    " explicit field list including those YY1_ fields for speed.
    SELECT *
      FROM i_deliverydocumentitem
      FOR ALL ENTRIES IN @lt_sales_items
      WHERE referencesddocument     = @lt_sales_items-salesdocument
        AND referencesddocumentitem = @lt_sales_items-salesdocumentitem
      INTO TABLE @DATA(lt_dlv).

    " Parent delivery items are the source of total quantities.
    " Batch-split child items are read separately to avoid counting
    " a parent quantity AND the same quantity in its children.
    DELETE lt_dlv WHERE higherlvlitmofbatspltitm IS NOT INITIAL.

    SORT lt_dlv BY referencesddocument
                   referencesddocumentitem
                   deliverydocument
                   deliverydocumentitem.

    SELECT *
      FROM zi_ds_del
      FOR ALL ENTRIES IN @lt_sales_items
      WHERE salesorder     = @lt_sales_items-salesdocument
        AND salesorderitem = @lt_sales_items-salesdocumentitem
      INTO TABLE @DATA(lt_deliveries).

    SELECT *
      FROM zi_ds_qty_so
      FOR ALL ENTRIES IN @lt_sales_items
      WHERE salesorder     = @lt_sales_items-salesdocument
        AND salesorderitem = @lt_sales_items-salesdocumentitem
      INTO TABLE @DATA(lt_pending).
    SORT lt_pending BY salesorder salesorderitem.

    DATA lr_prod TYPE RANGE OF i_salesdocumentitem-product.
    DATA lr_plnt TYPE RANGE OF i_salesdocumentitem-plant.

    lr_prod = VALUE #(
      FOR s IN lt_sales_items
      ( sign = 'I' option = 'EQ' low = s-product ) ).
    lr_plnt = VALUE #(
      FOR s IN lt_sales_items
      ( sign = 'I' option = 'EQ' low = s-plant ) ).

    " Include changed delivery products/plants in stock/UoM reads.
    LOOP AT lt_dlv INTO DATA(ls_delivery_range).
      IF ls_delivery_range-product IS NOT INITIAL.
        APPEND VALUE #(
          sign = 'I' option = 'EQ'
          low = ls_delivery_range-product ) TO lr_prod.
      ENDIF.
      IF ls_delivery_range-plant IS NOT INITIAL.
        APPEND VALUE #(
          sign = 'I' option = 'EQ'
          low = ls_delivery_range-plant ) TO lr_plnt.
      ENDIF.
    ENDLOOP.

    SORT lr_prod.
    SORT lr_plnt.
    DELETE ADJACENT DUPLICATES FROM lr_prod COMPARING ALL FIELDS.
    DELETE ADJACENT DUPLICATES FROM lr_plnt COMPARING ALL FIELDS.

    " Stock: quantity in material base unit.
    SELECT product,
           plant,
           SUM( matlwrhsstkqtyinmatlbaseunit ) AS stock_qty
      FROM i_stockquantitycurrentvalue_2( p_displaycurrency = 'INR' )
      WITH PRIVILEGED ACCESS
      WHERE product           IN @lr_prod
        AND plant             IN @lr_plnt
        AND valuationareatype = '3'
      GROUP BY product, plant
      INTO TABLE @DATA(lt_stock).
    SORT lt_stock BY product plant.

    " Product UoM: fallback for missing sales-document ratio;
    " also used to convert available stock into BAG.
    SELECT product,
           alternativeunit,
           baseunit,
           quantitynumerator,
           quantitydenominator
      FROM i_productunitsofmeasure
      WHERE product IN @lr_prod
      INTO TABLE @DATA(lt_uom).
    SORT lt_uom BY product alternativeunit.

    " No global product/plant picking-status aggregation:
    " batch quantities are calculated per actual delivery parent item.

    SELECT businesspartner,
           businesspartnerfullname
      FROM i_businesspartner
      FOR ALL ENTRIES IN @lt_sales_items
      WHERE businesspartner = @lt_sales_items-soldtoparty
      INTO TABLE @DATA(lt_bp).
    SORT lt_bp BY businesspartner.

    "============================================================
    " 5. Build results
    "============================================================
    LOOP AT lt_sales_items INTO DATA(ls_si).

      " Stock in base unit.
      READ TABLE lt_stock INTO DATA(ls_stk)
        WITH KEY product = ls_si-product
                 plant   = ls_si-plant BINARY SEARCH.
      DATA(lv_stock_qty) = COND #(
        WHEN sy-subrc = 0 THEN ls_stk-stock_qty ELSE 0 ).

      " BAG conversion: base -> BAG = base * denominator / numerator.
      READ TABLE lt_uom INTO DATA(ls_bag)
        WITH KEY product = ls_si-product
                 alternativeunit = 'BAG' BINARY SEARCH.
      DATA(lv_qty) = COND decfloat34(
        WHEN sy-subrc = 0
         AND ls_bag-quantitynumerator > 0
         AND ls_bag-quantitydenominator > 0
        THEN lv_stock_qty
             * ls_bag-quantitydenominator
             / ls_bag-quantitynumerator
        ELSE 0 ).

      " Product sales-UoM record used ONLY if sales-document
      " conversion factors are not maintained/valid.
      READ TABLE lt_uom INTO DATA(ls_uom)
        WITH KEY product         = ls_si-product
                 alternativeunit = ls_si-orderquantityunit
        BINARY SEARCH.
      IF sy-subrc <> 0.
        CLEAR ls_uom.
      ENDIF.

      DATA lv_numerator   TYPE decfloat34.
      DATA lv_denominator TYPE decfloat34.
      CLEAR: lv_numerator, lv_denominator.

      IF ls_si-ordertobasequantitynmrtr > 0
         AND ls_si-ordertobasequantitydnmntr > 0.
        " Primary: exact conversion stored on sales document.
        lv_numerator = ls_si-ordertobasequantitynmrtr.
        lv_denominator = ls_si-ordertobasequantitydnmntr.
      ELSEIF ls_si-orderquantityunit = ls_si-baseunit
         AND ls_si-baseunit IS NOT INITIAL.
        " Same unit - one-to-one conversion.
        lv_numerator = 1.
        lv_denominator = 1.
      ELSEIF ls_uom-quantitynumerator > 0
         AND ls_uom-quantitydenominator > 0.
        " Fallback: product master conversion.
        lv_numerator = ls_uom-quantitynumerator.
        lv_denominator = ls_uom-quantitydenominator.
      ENDIF.

      DATA(lv_base_unit) = ls_si-baseunit.
      IF lv_base_unit IS INITIAL.
        lv_base_unit = ls_uom-baseunit.
      ENDIF.

      DATA lv_orderqty_base TYPE zce_dispatch_sales-orderqtybase.
      lv_orderqty_base = COND #(
        WHEN lv_denominator > 0
        THEN ls_si-orderquantity * lv_numerator / lv_denominator
        ELSE ls_si-orderquantity ).

      READ TABLE lt_bp INTO DATA(ls_bp)
        WITH KEY businesspartner = ls_si-soldtoparty BINARY SEARCH.
      IF sy-subrc <> 0.
        CLEAR ls_bp.
      ENDIF.

      DATA(ls_base) = VALUE zce_dispatch_sales(
        salesorder       = ls_si-salesdocument
        salesorderitem   = ls_si-salesdocumentitem
        product          = ls_si-product
        plant            = ls_si-plant
        orderqty         = ls_si-orderquantity
        orderqtybase     = lv_orderqty_base
        ordersalesunit   = ls_si-orderquantityunit
        orderbaseunit    = lv_base_unit
        pcqty            = ls_si-confddelivqtyinorderqtyunit
        color            = ls_si-yy1_color1_sdi
        zsize            = ls_si-yy1_size1_sdi
        availableqty     = lv_stock_qty
        availableqtybg   = lv_qty
        pendingsalesunit = ls_si-orderquantityunit
        pendingbaseunit  = lv_base_unit
        dissalesunit     = ls_si-orderquantityunit
        disbaseunit      = lv_base_unit
        customer         = ls_si-soldtoparty
        customername     = ls_bp-businesspartnerfullname
        salesorg         = ls_si-salesorganization
        zwbsalesunit     = ls_si-orderquantityunit
        zwbbaseunit      = lv_base_unit
        zwobsalesunit    = ls_si-orderquantityunit
        zwobbaseunit     = lv_base_unit
        zunit            = ls_si-orderquantityunit ).

      READ TABLE lt_pending INTO DATA(ls_pending)
        WITH KEY salesorder     = ls_si-salesdocument
                 salesorderitem = ls_si-salesdocumentitem BINARY SEARCH.
      IF sy-subrc = 0.
        APPEND VALUE #( BASE ls_base
          orderqty       = ls_pending-orderquantity
          orderqtybase   = ls_pending-orderquantityinbaseunit
          pendingqty     = ls_pending-pendingquantity
          pendingqtybase = ls_pending-pendingquantityinbaseunit ) TO lt_result.
      ENDIF.

      LOOP AT lt_deliveries INTO DATA(ls_delivery)
        WHERE salesorder = ls_si-salesdocument
          AND salesorderitem = ls_si-salesdocumentitem.
        DATA(ls_delivery_result) = VALUE zce_dispatch_sales( BASE ls_base
          delivery       = ls_delivery-delivery
          deliveryitem   = ls_delivery-deliveryitem
          pstatus        = ls_delivery-pstatus
          goods          = ls_delivery-goods
          disqty         = ls_delivery-deliveryquantity
          disqtybase     = ls_delivery-deliveryquantityinbaseunit
          zqty           = ls_delivery-deliveryquantity
          dissalesunit   = ls_delivery-deliveryunit
          disbaseunit    = ls_delivery-baseunit
          zunit          = ls_delivery-deliveryunit
          zwbqty         = ls_delivery-withbatchquantity
          zwbqtybase     = ls_delivery-withbatchquantityinbaseunit
          zwobqty        = ls_delivery-deliveryquantity - ls_delivery-withbatchquantity
          zwobqtybase    = ls_delivery-deliveryquantityinbaseunit - ls_delivery-withbatchquantityinbaseunit
          zwbsalesunit   = ls_delivery-deliveryunit
          zwobsalesunit  = ls_delivery-deliveryunit
          zwbbaseunit    = ls_delivery-baseunit
          zwobbaseunit   = ls_delivery-baseunit ).

        READ TABLE lt_dlv INTO DATA(ls_d)
          WITH KEY referencesddocument     = ls_si-salesdocument
                   referencesddocumentitem = ls_si-salesdocumentitem
                   deliverydocument        = ls_delivery-delivery
                   deliverydocumentitem    = ls_delivery-deliveryitem BINARY SEARCH.
        IF sy-subrc = 0.
          IF ls_d-product IS NOT INITIAL.
            ls_delivery_result-product = ls_d-product.
          ENDIF.
          IF ls_d-plant IS NOT INITIAL.
            ls_delivery_result-plant = ls_d-plant.
          ENDIF.
          ASSIGN COMPONENT gc_dlv_size_field OF STRUCTURE ls_d TO FIELD-SYMBOL(<size>).
          IF sy-subrc = 0 AND <size> IS NOT INITIAL.
            ls_delivery_result-zsize = <size>.
          ENDIF.
          ASSIGN COMPONENT gc_dlv_color_field OF STRUCTURE ls_d TO FIELD-SYMBOL(<color>).
          IF sy-subrc = 0 AND <color> IS NOT INITIAL.
            ls_delivery_result-color = <color>.
          ENDIF.
        ENDIF.

        READ TABLE lt_stock INTO DATA(ls_dlv_stock)
          WITH KEY product = ls_delivery_result-product
                   plant   = ls_delivery_result-plant BINARY SEARCH.
        ls_delivery_result-availableqty = COND #(
          WHEN sy-subrc = 0 THEN ls_dlv_stock-stock_qty ELSE 0 ).

        READ TABLE lt_uom INTO DATA(ls_dlv_bag)
          WITH KEY product = ls_delivery_result-product
                   alternativeunit = 'BAG' BINARY SEARCH.
        ls_delivery_result-availableqtybg = COND #(
          WHEN sy-subrc = 0 AND ls_dlv_bag-quantitynumerator > 0 AND ls_dlv_bag-quantitydenominator > 0
          THEN ls_delivery_result-availableqty * ls_dlv_bag-quantitydenominator / ls_dlv_bag-quantitynumerator
          ELSE 0 ).
        APPEND ls_delivery_result TO lt_result.
      ENDLOOP.
    ENDLOOP.

    "============================================================
    " 6. Final filters
    "============================================================
    SORT lt_result BY salesorder salesorderitem delivery deliveryitem.
    IF lr_delivery_item IS NOT INITIAL.
      DELETE lt_result WHERE deliveryitem NOT IN lr_delivery_item.
    ENDIF.
    IF lr_del IS NOT INITIAL.
      DELETE lt_result WHERE delivery NOT IN lr_del.
    ENDIF.
    IF lr_pstatus IS NOT INITIAL.
      DELETE lt_result WHERE pstatus NOT IN lr_pstatus.
    ENDIF.
    IF lr_goods IS NOT INITIAL.
      DELETE lt_result WHERE goods NOT IN lr_goods.
    ENDIF.

    "============================================================
    " 7. RAP pagination and response
    "============================================================
    DATA(lv_top)  = io_request->get_paging( )->get_page_size( ).
    DATA(lv_skip) = io_request->get_paging( )->get_offset( ).

    IF lv_top < 0.
      lv_top = lines( lt_result ).
    ENDIF.

    IF io_request->is_data_requested( ).
      DATA(lv_index) = 0.
      LOOP AT lt_result INTO DATA(ls_pg).
        lv_index += 1.
        IF lv_index > lv_skip AND lv_index <= lv_skip + lv_top.
          APPEND ls_pg TO lt_paged.
        ENDIF.
      ENDLOOP.

      io_response->set_data( lt_paged ).
    ENDIF.

    IF io_request->is_total_numb_of_rec_requested( ).
      io_response->set_total_number_of_records(
        CONV int8( lines( lt_result ) ) ).
    ENDIF.
  ENDMETHOD.
ENDCLASS.
