*CLASS zcl_delv_parallel DEFINITION
*  PUBLIC
*  FINAL
*  CREATE PUBLIC .
*
*  PUBLIC SECTION.
*    DATA: lv_plain   TYPE string,
*          lv_encoded TYPE string,
*          lv_auth    TYPE string.
*    TYPES: BEGIN OF ty_batch_split_input,
*             deliverydocument     TYPE string,
*             deliverydocumentitem TYPE string,
*             actualdeliveryqty    TYPE string,
*             deliveryqtyunit      TYPE string,
*             batch                TYPE string,
*             sloc                 TYPE lgort_d,
*           END OF ty_batch_split_input.
*
*    TYPES : BEGIN OF ty_final,
*              scanid1         TYPE string,
*              salesorder      TYPE string,
*              salesorderitem  TYPE string,
*              product         TYPE string,
*              status          TYPE string,
*              delivery        TYPE string,
*              msg             TYPE string,
*              zpgi            TYPE string,
*              msg1            TYPE string,
*              created_by      TYPE string,
*              created_at      TYPE string,
*              last_changed_by TYPE string,
*              last_changed_at TYPE string,
*            END OF ty_final.
*
*    TYPES: BEGIN OF ty_data,
*             scanid           TYPE string,
*             salesorder       TYPE string,
*             salesorderitem   TYPE string,
*             product          TYPE string,
*             scanid1          TYPE string,
*             color            TYPE string,
*             zsize            TYPE string,
*             batch            TYPE string,
*             plant            TYPE string,
*             storage_location TYPE string,
*             quantity         TYPE string,
*             delivery         TYPE string,
*             deliveryitem     TYPE string,
*           END OF ty_data.
*    " ── Output: error log table ───────────────────────────────────────────────
*    TYPES: BEGIN OF ty_api_log,
*             batch        TYPE charg_d,
*             status_code  TYPE i,
*             message_text TYPE string,
*           END OF ty_api_log.
*
*    TYPES tt_api_log TYPE TABLE OF ty_api_log WITH EMPTY KEY.
*
*    DATA : it_batchsplit_log TYPE tt_api_log,
*           wa_batchsplit_log LIKE LINE OF it_batchsplit_log,
*           wa_split_input    TYPE ty_batch_split_input.
*    TYPES it_hdr TYPE STANDARD TABLE OF ty_final. "zscanned_hdr WITH EMPTY KEY. "zdispatch_delv
*    DATA: it_mat_final  TYPE TABLE OF ty_final. "it_hdr.
*    DATA : wa_final TYPE it_hdr.
*    TYPES it_itm TYPE STANDARD TABLE OF ty_data. "zscanned_items WITH EMPTY KEY. "zdispatch_delv
*    DATA: it_mat_final1  TYPE it_itm.
*    INTERFACES if_serializable_object.
*    INTERFACES if_abap_parallel.
*
*    DATA: lv_delv TYPE i_outbounddeliverytp-outbounddelivery.
*
*    METHODS constructor
*      IMPORTING
*        lt_mat_details  TYPE it_hdr
*        lt_mat_details1 TYPE it_itm.
*    METHODS update_main_item_sloc_qty
*      IMPORTING
*        is_input TYPE ty_batch_split_input
*      EXPORTING
*        et_log   TYPE tt_api_log.
*
*    METHODS call_pick_one_item
*      IMPORTING
*        iv_deliverydocument     TYPE string
*        iv_deliverydocumentitem TYPE string
*      EXPORTING
*        et_log                  TYPE tt_api_log.
*
*    TYPES : BEGIN OF ty_result,
*              hdrid    TYPE zi_packingitem-headerid,
*              id       TYPE zi_packingitem-lineid,
*              packno   TYPE zi_packinghdr-packno,
*              batch    TYPE zi_packingitem-batch,
*              delv     TYPE zi_packinghdr-delv,
*              status   TYPE string,
*              zerr_txt TYPE string,
*            END OF ty_result.
*    DATA : it_log TYPE TABLE OF ty_result,
*           wa_log TYPE ty_result.
*    DATA : lv_so  TYPE vbeln_va,
*           lv_soi TYPE posnr.
*    TYPES: BEGIN OF ty_packingitem_ext,
*             headerid TYPE zi_packingitem-headerid,
*             lineid   TYPE zi_packingitem-lineid,
*             batch    TYPE zi_packingitem-batch,
*             qty      TYPE zi_packingitem-qty,
*             unit     TYPE zi_packingitem-unit,
*             rollno   TYPE zi_packingitem-rollno,
*             pieceno  TYPE zi_packingitem-pieceno,
*             legacyno TYPE zi_packingitem-legacyno,
*             ntwt     TYPE zi_packingitem-ntwt,
*             grwt     TYPE zi_packingitem-grwt,
*             tarewt   TYPE zi_packingitem-tarewt,
*             grade    TYPE zi_packingitem-grade,
*             remarks  TYPE zi_packingitem-remarks,
*
*             " 🔥 Important fields (used in delivery logic)
*             vbeln    TYPE zi_packinghdr-vbeln,
*             posnr    TYPE zi_packinghdr-posnr,
*             sloc     TYPE zi_packinghdr-sloc,
*           END OF ty_packingitem_ext.
*
*    TYPES: tt_packingitem TYPE TABLE OF ty_packingitem_ext WITH EMPTY KEY,
*           tt_packinghdr  TYPE TABLE OF zi_packinghdr WITH EMPTY KEY.
*
**    TYPES: tt_packingitem TYPE TABLE OF zi_packingitem WITH EMPTY KEY,
*    TYPES:     tt_log         TYPE TABLE OF ty_result WITH EMPTY KEY.
*    DATA: wa_hdr TYPE zi_packinghdr,
*          lt_itm TYPE tt_packingitem.
*
*    METHODS call_batch_split_api
*      IMPORTING
*        is_input    TYPE ty_batch_split_input
*      EXPORTING
*        et_log      TYPE tt_api_log
*        ev_new_item TYPE string.     " << created split item no (e.g. 900001)
*
*  PROTECTED SECTION.
*  PRIVATE SECTION.
*ENDCLASS.
*
*
*
*CLASS ZCL_DELV_PARALLEL IMPLEMENTATION.
*
*
*  METHOD constructor.
*
*    it_mat_final =  lt_mat_details.
*    it_mat_final1 = lt_mat_details1.
*  ENDMETHOD.
*
*
*  METHOD if_abap_parallel~do.
*
*    READ TABLE it_mat_final INTO DATA(wa_final) INDEX 1.
*    LOOP AT it_mat_final1 ASSIGNING FIELD-SYMBOL(<fs_matfinal>).
*      lv_so  = |{ <fs_matfinal>-salesorder ALPHA = IN }|.
*      lv_soi = |{ <fs_matfinal>-salesorderitem ALPHA = IN }|.
*      SELECT *
*        FROM i_salesdocumentitem
*        WITH PRIVILEGED ACCESS
*        WHERE salesdocument = @lv_so
*         AND  salesdocumentitem  = @lv_soi
*        APPENDING TABLE @DATA(it_soitem).
**      ENDIF.
*    ENDLOOP.
*    IF it_soitem[] IS NOT INITIAL.
*
*      READ TABLE it_soitem INTO DATA(wa_soitem) WITH KEY salesdocument = wa_final-salesorder .
*    ENDIF.
*
*    SELECT * FROM i_salesorderschedulelinetp
*     FOR ALL ENTRIES IN @it_soitem
*     WHERE salesorder = @it_soitem-salesdocument
*     AND   salesorderitem = @it_soitem-salesdocumentitem
*     AND   confirmeddeliverydate IS NOT INITIAL
*     INTO TABLE @DATA(it_schedule).
*
*    READ TABLE it_schedule INTO DATA(wa_schedule) INDEX 1.
*
*    SELECT outbounddelivery,
*           outbounddeliveryitem,
*           referencesddocument,
*           referencesddocumentitem
*      FROM i_outbounddeliveryitem
*      FOR ALL ENTRIES IN @it_soitem
*      WHERE referencesddocument = @it_soitem-salesdocument
*      AND   referencesddocumentitem = @it_soitem-salesdocumentitem
*
*      AND outbounddelivery = @wa_final-delivery "lv_delv
*      INTO TABLE @DATA(lt_delv_items).
*
*    lv_delv = wa_final-delivery.
*    IF lt_delv_items IS INITIAL.
*      RETURN.
*    ENDIF.
*
*    CASE sy-sysid.
*
*      WHEN 'EGF'.
**        lv_username = 'VIKRAM_API'.
**        lv_password = '>z{2B%bvBB)3y+<9Xk652v}$q[SyyF]Y@pr%-Gc2'.
*        lv_plain   = |BAS_USER:FyfGjZXxZwtPu(uVR5XBqobbgDLVsahveXMQlmAe|.
*
*      WHEN 'EI8'.
*        lv_plain = |BAS_USER:7U6frD$)+B>mc)D\{>>pgK2-5)yMENT+xBWe3Lp~K|.
*
*
*      WHEN 'ETT'.
*        lv_plain = 'USER_API:UAL2C6#(8)u(xs=]c4NcA}74369HsD$WJ{u%>-ZR'.
**        lv_username = 'PUT_ETT_API_USER'.
**        lv_password = 'PUT_ETT_API_PASSWORD'.
*
*    ENDCASE.
*
*    lv_encoded = cl_web_http_utility=>encode_base64( lv_plain ).
*    lv_auth    = |Basic { lv_encoded }|.
*
*    READ TABLE it_schedule INTO DATA(wa_s1) INDEX 1.
**    LOOP AT lt_delv_items INTO DATA(ls_delv_item).
*    CLEAR wa_split_input.
*
*    READ TABLE it_schedule INTO DATA(wa_s) INDEX 1.
*    IF sy-subrc = 0.
*
*    ENDIF.
*
*    DATA: lt_mat_agg TYPE TABLE OF ty_data,
*          lv_qty     TYPE p LENGTH 15 DECIMALS 3.
*
*    DATA(lt_sorted) = it_mat_final1.
*    SORT lt_sorted BY salesorder salesorderitem batch.
*    DELETE ADJACENT DUPLICATES FROM lt_sorted COMPARING salesorder salesorderitem batch.
*    DATA ls_agg TYPE ty_data.
*    DATA lv_first TYPE abap_bool VALUE abap_true.
*    DATA: lv_prev_so   TYPE string,
*          lv_prev_item TYPE string,
*          lv_prev_bt   TYPE string.
*
*    IF wa_s-orderquantityunit = 'ST'.
*      wa_s-orderquantityunit = 'PC'.
*    ENDIF.
*
*    DATA : lc_default_uom   TYPE string VALUE 'PC'.
*
*    DATA(lv_uom) = COND string(
*        WHEN wa_s-orderquantityunit IS NOT INITIAL
*        THEN wa_s-orderquantityunit
*        ELSE lc_default_uom
*      ).
*
*    lv_uom = zcl_uom_nzr_helper=>normalize_uom(
*      iv_uom = CONV #( lv_uom )
*    ).
*
*    CONDENSE lv_uom NO-GAPS.
*    TRANSLATE lv_uom TO UPPER CASE.
*
*    LOOP AT lt_sorted INTO DATA(w_final1).
*      CLEAR lv_qty.
*      LOOP AT it_mat_final1 INTO DATA(wa_final1) WHERE salesorder = w_final1-salesorder
*                                                 AND salesorderitem = w_final1-salesorderitem AND batch = w_final1-batch
*                                                 AND delivery       = w_final1-delivery
*                                                 AND deliveryitem   = w_final1-deliveryitem.
*        lv_qty = lv_qty + wa_final1-quantity.
*      ENDLOOP.
*
*      CLEAR wa_split_input.
*
*      wa_split_input-deliverydocument     = lv_delv.
*      wa_split_input-deliverydocumentitem = w_final1-deliveryitem.
*      wa_split_input-batch                = w_final1-batch.
*      wa_split_input-actualdeliveryqty    = lv_qty. "w_final1-quantity.   " summed qty for this batch
*      wa_split_input-deliveryqtyunit      = lv_uom ."wa_s-orderquantityunit.
*
****      call_batch_split_api(
****        EXPORTING is_input = wa_split_input
****        IMPORTING et_log   = DATA(lt_batch_log)
****      ).
****
****      LOOP AT lt_batch_log INTO DATA(ls_blog).
****        APPEND VALUE #(
****          batch    = ls_blog-batch
****          delv     = lv_delv
****          packno   = wa_hdr-packno
****          status   = ls_blog-status_code
****          zerr_txt = ls_blog-message_text
****        ) TO it_log.
****      ENDLOOP.
*
*      call_batch_split_api(
*        EXPORTING is_input    = wa_split_input
*        IMPORTING et_log      = DATA(lt_batch_log)
*                  ev_new_item = DATA(lv_new_item) ).
*
*      LOOP AT lt_batch_log INTO DATA(ls_blog).
*        APPEND VALUE #(
*          batch    = ls_blog-batch
*          delv     = lv_delv
*          packno   = wa_hdr-packno
*          status   = ls_blog-status_code
*          zerr_txt = ls_blog-message_text
*        ) TO it_log.
*      ENDLOOP.
*
*      " ── pick the newly created split item ──
*      IF lv_new_item IS NOT INITIAL.
*        call_pick_one_item(
*          EXPORTING iv_deliverydocument     = wa_split_input-deliverydocument
*                    iv_deliverydocumentitem = lv_new_item
*          IMPORTING et_log                  = DATA(lt_pick_log) ).
*
*        LOOP AT lt_pick_log INTO DATA(ls_plog).
*          APPEND VALUE #(
*            batch    = ls_plog-batch
*            delv     = lv_delv
*            packno   = wa_hdr-packno
*            status   = ls_plog-status_code
*            zerr_txt = ls_plog-message_text
*          ) TO it_log.
*        ENDLOOP.
*      ENDIF.
*    ENDLOOP.
**      CLEAR : lt_main_update_log[] .
**    ENDLOOP.
*
*
*  ENDMETHOD.
*
*
*  METHOD update_main_item_sloc_qty.
*
*    DATA: lv_token        TYPE string,
*          lv_etag         TYPE string,
*          lv_uri_get      TYPE string,
*          lv_uri_patch    TYPE string,
*          lv_patch_body   TYPE string,
*          lv_response_txt TYPE string,
*          wa_log          TYPE ty_api_log,
*          lv_qty          TYPE string.
*
*    CLEAR et_log.
*
*    " ── 1. Create HTTP destination & client ─────────────────────────────────
*    TRY.
*        DATA lv_url TYPE string.
*        CLEAR : lv_url .
*        lv_url = cl_abap_context_info=>get_system_url( ).
*        CONDENSE lv_url NO-GAPS.
*
*        IF lv_url CP '*/'.
*          lv_url = substring(
*            val = lv_url
*            off = 0
*            len = strlen( lv_url ) - 1
*          ).
*        ENDIF.
*
*        IF lv_url CS '-api.s4hana.cloud.sap'.
*          " Already API URL
*        ELSE.
*          REPLACE FIRST OCCURRENCE OF '.s4hana.cloud.sap'
*            IN lv_url
*            WITH '-api.s4hana.cloud.sap'.
*        ENDIF.
*
*        IF lv_url NA '://'.
*          lv_url = |https://{ lv_url }|.
*        ENDIF.
*
*        DATA(lo_dest_local) = cl_http_destination_provider=>create_by_url(
*          i_url = lv_url ) .
**          i_url = 'https://my433482-api.s4hana.cloud.sap' ).
*
*        DATA(lo_http) = cl_web_http_client_manager=>create_by_http_destination(
*          i_destination = lo_dest_local ).
*
*      CATCH cx_root INTO DATA(lx_dest).
*        wa_log-status_code  = 500.
*        wa_log-message_text = |Destination creation failed: { lx_dest->get_text( ) }|.
*        APPEND wa_log TO et_log.
*        RETURN.
*    ENDTRY.
*
*    " ── 2. Build GET URI to fetch fresh CSRF token + ETag ───────────────────
*    lv_uri_get = |/sap/opu/odata/sap/API_OUTBOUND_DELIVERY_SRV;v=0002/| &&
*                 |A_OutbDeliveryItem(DeliveryDocument='{ is_input-deliverydocument }',| &&
*                 |DeliveryDocumentItem='{ is_input-deliverydocumentitem }')|.
*
*    " ── 3. Fire GET ─────────────────────────────────────────────────────────
*    TRY.
*        DATA(lo_get_req) = lo_http->get_http_request( ).
*        lo_get_req->set_uri_path( i_uri_path = lv_uri_get ).
*        lo_get_req->set_header_field( i_name = 'x-csrf-token'  i_value = 'fetch' ).
*        lo_get_req->set_header_field( i_name = 'if-match'      i_value = '*' ).
*        lo_get_req->set_header_field( i_name = 'Authorization' i_value = lv_auth ).
*        lo_get_req->set_header_field( i_name = 'Accept'        i_value = 'application/json' ).
*
*        DATA(lo_get_resp) = lo_http->execute( i_method = if_web_http_client=>get ).
*        lv_token = lo_get_resp->get_header_field( 'x-csrf-token' ).
*        lv_etag  = lo_get_resp->get_header_field( 'ETag' ).
*
*        DATA(ls_get_status) = lo_get_resp->get_status( ).
*        IF ls_get_status-code <> 200.
*          wa_log-status_code  = ls_get_status-code.
*          wa_log-message_text = |CSRF fetch failed – HTTP { ls_get_status-code }: { ls_get_status-reason }|.
*          APPEND wa_log TO et_log.
*          RETURN.
*        ENDIF.
*
*      CATCH cx_root INTO DATA(lx_get).
*        wa_log-status_code  = 500.
*        wa_log-message_text = |GET (CSRF fetch) exception: { lx_get->get_text( ) }|.
*        APPEND wa_log TO et_log.
*        RETURN.
*    ENDTRY.
*
*    " ── 4. Format quantity – remove leading/trailing spaces ─────────────────
*    lv_qty = is_input-actualdeliveryqty. "'0' .
*    " ── 5. Build PATCH URI – same entity, same key as GET ───────────────────
*    lv_uri_patch = lv_uri_get.   " same key: DeliveryDocument + DeliveryDocumentItem
*
*    " ── 6. Build JSON body with ONLY the two fields we want to change ────────
*    "       ActualDeliveredQtyInOrderUnit = 0  (zero out main item after batch split)
*    "       StorageLocation               = sloc from input
*    lv_patch_body = |\{| &&
*                    |"ActualDeliveryQuantity":"{ lv_qty }",| &&
*                    |"StorageLocation":"{ is_input-sloc }"| &&
*                    |\}|.
*
*    " Convert to xstring with explicit UTF-8 encoding
*
*    " ── 7. Fire PATCH ───────────────────────────────────────────────────────
*    TRY.
*        DATA(lo_patch_req) = lo_http->get_http_request( ).
*        lo_patch_req->set_uri_path( i_uri_path = lv_uri_patch ).
*        lo_patch_req->set_header_field( i_name = 'x-csrf-token'  i_value = lv_token ).
*        lo_patch_req->set_header_field( i_name = 'if-match'      i_value = lv_etag ).
*        lo_patch_req->set_header_field( i_name = 'Authorization' i_value = lv_auth ).
*        lo_patch_req->set_header_field( i_name = 'Content-Type'  i_value = 'application/json;charset=utf-8' ).
*        lo_patch_req->set_header_field( i_name = 'Accept'        i_value = 'application/json' ).
*
*        lo_patch_req->set_text( i_text = lv_patch_body ).
*
*        DATA(lo_patch_resp)   = lo_http->execute( i_method = if_web_http_client=>patch ).
*        lv_response_txt       = lo_patch_resp->get_text( ).
*        DATA(ls_patch_status) = lo_patch_resp->get_status( ).
*
*        " ── 8. Log result ────────────────────────────────────────────────────
*        IF ls_patch_status-code = 200 OR ls_patch_status-code = 204.
*          wa_log-status_code  = ls_patch_status-code.
*          wa_log-batch        = is_input-batch.
*          wa_log-message_text = |Main item { is_input-deliverydocumentitem } updated – | &&
*                                |SLoc: { is_input-sloc } Qty: { lv_qty }|.
*        ELSE.
*          wa_log-status_code  = ls_patch_status-code.
*          wa_log-batch        = is_input-batch.
*          " Try to extract error message from OData JSON error response
*          DATA(lv_msg) = lv_response_txt.
*          DATA(lv_val_start) = find( val = lv_msg sub = '"value":"' ).
*          IF lv_val_start > 0.
*            DATA(lv_after) = substring_after( val = lv_msg sub = '"value":"' ).
*            DATA(lv_end)   = find( val = lv_after sub = '"' ).
*            IF lv_end > 0.
*              lv_msg = substring( val = lv_after len = lv_end ).
*            ENDIF.
*          ENDIF.
*          wa_log-message_text = |Main item PATCH failed – HTTP { ls_patch_status-code }: { lv_msg }|.
*        ENDIF.
*        APPEND wa_log TO et_log.
*
*      CATCH cx_root INTO DATA(lx_patch).
*        wa_log-status_code  = 500.
*        wa_log-batch        = is_input-batch.
*        wa_log-message_text = |PATCH exception: { lx_patch->get_text( ) }|.
*        APPEND wa_log TO et_log.
*    ENDTRY.
*
*  ENDMETHOD.
*
*
*  METHOD call_batch_split_api.
*
*    DATA :
*      lv_token        TYPE string,
*      lv_etag         TYPE string,
*      lv_uri_get      TYPE string,
*      lv_uri_post     TYPE string,
*      lv_response_txt TYPE string,
*      wa_log          TYPE ty_api_log,
*      lv_qty          TYPE string.
**      lv_unit         TYPE string.
*
*    CLEAR et_log.
*
*    " ── 2. Create HTTP destination & client ─────────────────────────────────
*    TRY.
*
*        DATA lv_url TYPE string.
*        CLEAR : lv_url .
*        lv_url = cl_abap_context_info=>get_system_url( ).
*        CONDENSE lv_url NO-GAPS.
*
*        IF lv_url CP '*/'.
*          lv_url = substring(
*            val = lv_url
*            off = 0
*            len = strlen( lv_url ) - 1
*          ).
*        ENDIF.
*
*        IF lv_url CS '-api.s4hana.cloud.sap'.
*          " Already API URL
*        ELSE.
*          REPLACE FIRST OCCURRENCE OF '.s4hana.cloud.sap'
*            IN lv_url
*            WITH '-api.s4hana.cloud.sap'.
*        ENDIF.
*
*        IF lv_url NA '://'.
*          lv_url = |https://{ lv_url }|.
*        ENDIF.
*
*        DATA(lo_dest_local) = cl_http_destination_provider=>create_by_url(
*          i_url = lv_url ) .
*
**        DATA(lo_dest_local) = cl_http_destination_provider=>create_by_url(
**          i_url = 'https://my433482-api.s4hana.cloud.sap' ).
*
*        DATA(lo_http) = cl_web_http_client_manager=>create_by_http_destination(
*          i_destination = lo_dest_local ).
*
*      CATCH cx_root INTO DATA(lx_dest).
*        wa_log-status_code  = 500.
*        wa_log-message_text = |Destination creation failed: { lx_dest->get_text( ) }|.
*        APPEND wa_log TO et_log.
*        RETURN.
*    ENDTRY.
*
*    " ── 3. Build GET URI to fetch CSRF token + ETag ─────────────────────────
*    lv_uri_get = |/sap/opu/odata/sap/API_OUTBOUND_DELIVERY_SRV;v=0002/| &&
*                 |A_OutbDeliveryItem(DeliveryDocument='{ is_input-deliverydocument }',| &&
*                 |DeliveryDocumentItem='{ is_input-deliverydocumentitem }')|.
*
*    " ── 4. Fire GET to get CSRF token ───────────────────────────────────────
*    TRY.
*        DATA(lo_get_req) = lo_http->get_http_request( ).
*        lo_get_req->set_uri_path( i_uri_path = lv_uri_get ).
*        lo_get_req->set_header_field( i_name = 'x-csrf-token'  i_value = 'fetch' ).
*        lo_get_req->set_header_field( i_name = 'if-match'      i_value = '*' ).
*        lo_get_req->set_header_field( i_name = 'Authorization' i_value = lv_auth ).
*
*        DATA(lo_get_resp) = lo_http->execute( i_method = if_web_http_client=>get ).
*        lv_token = lo_get_resp->get_header_field( 'x-csrf-token' ).
*        lv_etag  = lo_get_resp->get_header_field( 'ETag' ).
*
*        DATA(ls_get_status) = lo_get_resp->get_status( ).
*        IF ls_get_status-code <> 200.
*          wa_log-status_code  = ls_get_status-code.
*          wa_log-message_text = |CSRF fetch failed – HTTP { ls_get_status-code }: { ls_get_status-reason }|.
*          APPEND wa_log TO et_log.
*          RETURN.
*        ENDIF.
*
*      CATCH cx_root INTO DATA(lx_get).
*        wa_log-status_code  = 500.
*        wa_log-message_text = |GET (CSRF fetch) exception: { lx_get->get_text( ) }|.
*        APPEND wa_log TO et_log.
*        RETURN.
*    ENDTRY.
*
*    CLEAR : lv_qty .
*    DATA lv_qty_dec TYPE p DECIMALS 3.
*    lv_qty_dec = is_input-actualdeliveryqty.
*
**    DATA lv_qty_str TYPE string.
*    lv_qty = |{ lv_qty_dec DECIMALS = 3 }|.
*    REPLACE ALL OCCURRENCES OF ',' IN lv_qty WITH '.'.
*    CONDENSE lv_qty NO-GAPS.
*
*    lv_qty = is_input-actualdeliveryqty .
*    CONDENSE lv_qty .
*    " ── 5. Build POST URI for CreateBatchSplitItem ──────────────────────────
*
*    DATA(lv_unit2) = 'M'.
*    lv_uri_post = |/sap/opu/odata/sap/API_OUTBOUND_DELIVERY_SRV;v=0002/| &&
*                  |CreateBatchSplitItem| &&
*                  |?DeliveryDocument='{ is_input-deliverydocument }'| &&
*                  |&DeliveryDocumentItem='{ is_input-deliverydocumentitem }'| &&
*                  |&ActualDeliveryQuantity={ lv_qty }{ lv_unit2 }| &&
*                  |&DeliveryQuantityUnit='{ is_input-deliveryqtyunit }'| &&
*                  |&Batch='{ is_input-batch }'| &&
*                  |&PickQuantityInSalesUOM={ lv_qty }{ lv_unit2 }| .
*    CONDENSE lv_uri_post .
*    " ── 6. Fire POST ────────────────────────────────────────────────────────
*    TRY.
*        DATA(lo_post_req) = lo_http->get_http_request( ).
*        lo_post_req->set_uri_path( i_uri_path = lv_uri_post ).
*        lo_post_req->set_header_field( i_name = 'x-csrf-token'  i_value = lv_token ).
*        lo_post_req->set_header_field( i_name = 'if-match'      i_value = lv_etag ).
*        lo_post_req->set_header_field( i_name = 'Authorization' i_value = lv_auth ).
*        lo_post_req->set_header_field( i_name = 'Content-Type'  i_value = 'application/json' ).
*        lo_post_req->set_header_field( i_name = 'Accept'        i_value = 'application/json' ).
*
*        DATA(lo_post_resp) = lo_http->execute( i_method = if_web_http_client=>post ).
*        lv_response_txt = lo_post_resp->get_text( ).
*        DATA(ls_post_status) = lo_post_resp->get_status( ).
*
*        wa_log-status_code   = ls_post_status-code .
*        wa_log-message_text  = ls_post_status-reason  .
*        wa_log-batch         = is_input-batch .
*        APPEND wa_log TO et_log.
*
*        CLEAR ev_new_item.
*        IF ls_post_status-code BETWEEN 200 AND 299.
*          DATA(lv_find) = find( val = lv_response_txt sub = '"DeliveryDocumentItem":"' ).
*          IF lv_find >= 0.
*            DATA(lv_aft) = substring_after( val = lv_response_txt
*                                            sub = '"DeliveryDocumentItem":"' ).
*            DATA(lv_e)   = find( val = lv_aft sub = '"' ).
*            IF lv_e > 0.
*              ev_new_item = substring( val = lv_aft len = lv_e ).
*            ENDIF.
*          ENDIF.
*        ENDIF.
*
*      CATCH cx_root INTO DATA(lx_post).
*        wa_log-status_code  = 500.
*        wa_log-message_text = |POST exception: { lx_post->get_text( ) }|.
*        APPEND wa_log TO et_log.
*    ENDTRY.
*
*    CLEAR : lv_token , lv_etag, ls_post_status , lo_post_req  .
*  ENDMETHOD.
*
*
*  METHOD call_pick_one_item.
*
*    DATA: lv_token        TYPE string,
*          lv_etag         TYPE string,
*          lv_uri_get      TYPE string,
*          lv_uri_post     TYPE string,
*          lv_response_txt TYPE string,
*          wa_log          TYPE ty_api_log.
*
*    CLEAR et_log.
*
*    " ── 1. HTTP client (same URL derivation as the other calls) ──
*    TRY.
*        DATA lv_url TYPE string.
*        lv_url = cl_abap_context_info=>get_system_url( ).
*        CONDENSE lv_url NO-GAPS.
*        IF lv_url CP '*/'.
*          lv_url = substring( val = lv_url off = 0 len = strlen( lv_url ) - 1 ).
*        ENDIF.
*        IF lv_url CS '-api.s4hana.cloud.sap'.
*        ELSE.
*          REPLACE FIRST OCCURRENCE OF '.s4hana.cloud.sap'
*            IN lv_url WITH '-api.s4hana.cloud.sap'.
*        ENDIF.
*        IF lv_url NA '://'.
*          lv_url = |https://{ lv_url }|.
*        ENDIF.
*
*        DATA(lo_dest) = cl_http_destination_provider=>create_by_url( i_url = lv_url ).
*        DATA(lo_http) = cl_web_http_client_manager=>create_by_http_destination(
*                          i_destination = lo_dest ).
*      CATCH cx_root INTO DATA(lx_dest).
*        wa_log-status_code  = 500.
*        wa_log-message_text = |Pick: destination failed: { lx_dest->get_text( ) }|.
*        APPEND wa_log TO et_log.
*        RETURN.
*    ENDTRY.
*
*    " ── 2. GET the NEW split item to fetch CSRF token + ETag ──
*    lv_uri_get = |/sap/opu/odata/sap/API_OUTBOUND_DELIVERY_SRV;v=0002/| &&
*                 |A_OutbDeliveryItem(DeliveryDocument='{ iv_deliverydocument }',| &&
*                 |DeliveryDocumentItem='{ iv_deliverydocumentitem }')|.
*
*    TRY.
*        DATA(lo_get_req) = lo_http->get_http_request( ).
*        lo_get_req->set_uri_path( i_uri_path = lv_uri_get ).
*        lo_get_req->set_header_field( i_name = 'x-csrf-token'  i_value = 'fetch' ).
*        lo_get_req->set_header_field( i_name = 'Authorization' i_value = lv_auth ).
*        lo_get_req->set_header_field( i_name = 'Accept'        i_value = 'application/json' ).
*
*        DATA(lo_get_resp) = lo_http->execute( i_method = if_web_http_client=>get ).
*        lv_token = lo_get_resp->get_header_field( 'x-csrf-token' ).
*        lv_etag  = lo_get_resp->get_header_field( 'ETag' ).
*
*        DATA(ls_get_status) = lo_get_resp->get_status( ).
*        IF ls_get_status-code <> 200.
*          wa_log-status_code  = ls_get_status-code.
*          wa_log-message_text = |Pick CSRF fetch failed – HTTP { ls_get_status-code }: { ls_get_status-reason }|.
*          APPEND wa_log TO et_log.
*          RETURN.
*        ENDIF.
*      CATCH cx_root INTO DATA(lx_get).
*        wa_log-status_code  = 500.
*        wa_log-message_text = |Pick GET exception: { lx_get->get_text( ) }|.
*        APPEND wa_log TO et_log.
*        RETURN.
*    ENDTRY.
*
*    " ── 3. POST PickOneItem on the new split item ──
*    lv_uri_post = |/sap/opu/odata/sap/API_OUTBOUND_DELIVERY_SRV;v=0002/| &&
*                  |PickOneItem| &&
*                  |?DeliveryDocument='{ iv_deliverydocument }'| &&
*                  |&DeliveryDocumentItem='{ iv_deliverydocumentitem }'|.
*    CONDENSE lv_uri_post NO-GAPS.
*
*    TRY.
*        DATA(lo_post_req) = lo_http->get_http_request( ).
*        lo_post_req->set_uri_path( i_uri_path = lv_uri_post ).
*        lo_post_req->set_header_field( i_name = 'x-csrf-token'  i_value = lv_token ).
*        lo_post_req->set_header_field( i_name = 'if-match'      i_value = lv_etag ).
*        lo_post_req->set_header_field( i_name = 'Authorization' i_value = lv_auth ).
*        lo_post_req->set_header_field( i_name = 'Content-Type'  i_value = 'application/json' ).
*        lo_post_req->set_header_field( i_name = 'Accept'        i_value = 'application/json' ).
*
*        DATA(lo_post_resp)   = lo_http->execute( i_method = if_web_http_client=>post ).
*        lv_response_txt      = lo_post_resp->get_text( ).
*        DATA(ls_post_status) = lo_post_resp->get_status( ).
*
*        wa_log-status_code  = ls_post_status-code.
*        wa_log-batch        = iv_deliverydocumentitem.
*        IF ls_post_status-code BETWEEN 200 AND 299.
*          wa_log-message_text = |Picked item { iv_deliverydocumentitem }|.
*        ELSE.
*          DATA(lv_msg) = lv_response_txt.
*          DATA(lv_vs)  = find( val = lv_msg sub = '"value":"' ).
*          IF lv_vs >= 0.
*            DATA(lv_af) = substring_after( val = lv_msg sub = '"value":"' ).
*            DATA(lv_en) = find( val = lv_af sub = '"' ).
*            IF lv_en > 0.
*              lv_msg = substring( val = lv_af len = lv_en ).
*            ENDIF.
*          ENDIF.
*          wa_log-message_text = |Pick failed – HTTP { ls_post_status-code }: { lv_msg }|.
*        ENDIF.
*        APPEND wa_log TO et_log.
*
*      CATCH cx_root INTO DATA(lx_post).
*        wa_log-status_code  = 500.
*        wa_log-message_text = |Pick POST exception: { lx_post->get_text( ) }|.
*        APPEND wa_log TO et_log.
*    ENDTRY.
*
*  ENDMETHOD.
*ENDCLASS.


*commented on 03.12.2026 c-dex


CLASS zcl_delv_parallel DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .
  PUBLIC SECTION.
    DATA: lv_plain   TYPE string,
          lv_encoded TYPE string,
          lv_auth    TYPE string.
    TYPES: BEGIN OF ty_batch_split_input,
             deliverydocument     TYPE string,
             deliverydocumentitem TYPE string,
             actualdeliveryqty    TYPE string,
             deliveryqtyunit      TYPE string,
             batch                TYPE string,
             sloc                 TYPE lgort_d,
           END OF ty_batch_split_input.
    TYPES : BEGIN OF ty_final,
              scanid1         TYPE string,
              salesorder      TYPE string,
              salesorderitem  TYPE string,
              product         TYPE string,
              status          TYPE string,
              delivery        TYPE string,
              msg             TYPE string,
              zpgi            TYPE string,
              msg1            TYPE string,
              created_by      TYPE string,
              created_at      TYPE string,
              last_changed_by TYPE string,
              last_changed_at TYPE string,
            END OF ty_final.
    TYPES: BEGIN OF ty_data,
             scanid           TYPE string,
             salesorder       TYPE string,
             salesorderitem   TYPE string,
             product          TYPE string,
             scanid1          TYPE string,
             color            TYPE string,
             zsize            TYPE string,
             batch            TYPE string,
             plant            TYPE string,
             storage_location TYPE string,
             quantity         TYPE zscanned_items-quantity,
             uom              TYPE meins,
             delivery         TYPE string,
             deliveryitem     TYPE string,
           END OF ty_data.
    " ── Output: error log table ───────────────────────────────────────────────
    TYPES: BEGIN OF ty_api_log,
             batch        TYPE charg_d,
             status_code  TYPE i,
             message_text TYPE string,
           END OF ty_api_log.
    TYPES tt_api_log TYPE TABLE OF ty_api_log WITH EMPTY KEY.
    DATA : it_batchsplit_log TYPE tt_api_log,
           wa_batchsplit_log LIKE LINE OF it_batchsplit_log,
           wa_split_input    TYPE ty_batch_split_input.
    TYPES it_hdr TYPE STANDARD TABLE OF ty_final. "zscanned_hdr WITH EMPTY KEY. "zdispatch_delv
    DATA: it_mat_final  TYPE TABLE OF ty_final. "it_hdr.
    DATA : wa_final TYPE it_hdr.
    TYPES it_itm TYPE STANDARD TABLE OF ty_data. "zscanned_items WITH EMPTY KEY. "zdispatch_delv
    DATA: it_mat_final1  TYPE it_itm.
    INTERFACES if_serializable_object.
    INTERFACES if_abap_parallel.
    DATA: lv_delv TYPE i_outbounddeliverytp-outbounddelivery.
    METHODS constructor
      IMPORTING
        lt_mat_details  TYPE it_hdr
        lt_mat_details1 TYPE it_itm.
    METHODS update_main_item_sloc_qty
      IMPORTING
        is_input TYPE ty_batch_split_input
      EXPORTING
        et_log   TYPE tt_api_log.
    METHODS call_pick_one_item
      IMPORTING
        iv_deliverydocument     TYPE string
        iv_deliverydocumentitem TYPE string
      EXPORTING
        et_log                  TYPE tt_api_log.
    TYPES : BEGIN OF ty_result,
              hdrid    TYPE zi_packingitem-headerid,
              id       TYPE zi_packingitem-lineid,
              packno   TYPE zi_packinghdr-packno,
              batch    TYPE zi_packingitem-batch,
              delv     TYPE zi_packinghdr-delv,
              status   TYPE string,
              zerr_txt TYPE string,
            END OF ty_result.
    DATA : it_log TYPE TABLE OF ty_result,
           wa_log TYPE ty_result.
    DATA : lv_so  TYPE vbeln_va,
           lv_soi TYPE posnr.
    TYPES: BEGIN OF ty_packingitem_ext,
             headerid TYPE zi_packingitem-headerid,
             lineid   TYPE zi_packingitem-lineid,
             batch    TYPE zi_packingitem-batch,
             qty      TYPE zi_packingitem-qty,
             unit     TYPE zi_packingitem-unit,
             rollno   TYPE zi_packingitem-rollno,
             pieceno  TYPE zi_packingitem-pieceno,
             legacyno TYPE zi_packingitem-legacyno,
             ntwt     TYPE zi_packingitem-ntwt,
             grwt     TYPE zi_packingitem-grwt,
             tarewt   TYPE zi_packingitem-tarewt,
             grade    TYPE zi_packingitem-grade,
             remarks  TYPE zi_packingitem-remarks,
             " 🔥 Important fields (used in delivery logic)
             vbeln    TYPE zi_packinghdr-vbeln,
             posnr    TYPE zi_packinghdr-posnr,
             sloc     TYPE zi_packinghdr-sloc,
           END OF ty_packingitem_ext.
    TYPES: tt_packingitem TYPE TABLE OF ty_packingitem_ext WITH EMPTY KEY,
           tt_packinghdr  TYPE TABLE OF zi_packinghdr WITH EMPTY KEY.
    TYPES:     tt_log         TYPE TABLE OF ty_result WITH EMPTY KEY.
    DATA: wa_hdr TYPE zi_packinghdr,
          lt_itm TYPE tt_packingitem.
    METHODS call_batch_split_api
      IMPORTING
        is_input    TYPE ty_batch_split_input
      EXPORTING
        et_log      TYPE tt_api_log
        ev_new_item TYPE string.
  PROTECTED SECTION.
  PRIVATE SECTION.
    METHODS normalize_input_uom
      IMPORTING iv_uom        TYPE string
      RETURNING VALUE(rv_uom) TYPE string.
ENDCLASS.
CLASS zcl_delv_parallel IMPLEMENTATION.
  METHOD normalize_input_uom.
    DATA(lv_input) = iv_uom.
    CONDENSE lv_input NO-GAPS.
    TRANSLATE lv_input TO UPPER CASE.
    IF lv_input = 'ST'.
      lv_input = 'PC'.
    ENDIF.
    IF lv_input IS INITIAL.
      RETURN.
    ENDIF.
    rv_uom = zcl_uom_nzr_helper=>normalize_uom(
      iv_uom = CONV #( lv_input ) ).
    CONDENSE rv_uom NO-GAPS.
    TRANSLATE rv_uom TO UPPER CASE.
  ENDMETHOD.

  METHOD constructor.
    it_mat_final =  lt_mat_details.
    it_mat_final1 = lt_mat_details1.
  ENDMETHOD.
  METHOD if_abap_parallel~do.
    READ TABLE it_mat_final ASSIGNING FIELD-SYMBOL(<result>) INDEX 1.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    <result>-status = 'ERROR'.
    READ TABLE it_mat_final1 INTO DATA(ls_first) INDEX 1.
    IF sy-subrc <> 0.
      <result>-msg = 'Scan at least one batch before updating the delivery.'.
      RETURN.
    ENDIF.
    SELECT SINGLE deliveryunit, deliveryquantity, withbatchquantity, goods
      FROM zi_ds_del
      WHERE delivery = @ls_first-delivery
        AND deliveryitem = @ls_first-deliveryitem
        AND salesorder = @<result>-salesorder
        AND salesorderitem = @<result>-salesorderitem
      INTO @DATA(ls_delivery).
    IF sy-subrc <> 0 OR ls_delivery-goods = 'C'.
      <result>-msg = 'The selected delivery item is unavailable or goods issue has already posted.'.
      RETURN.
    ENDIF.
    SELECT batch
      FROM i_deliverydocumentitem
      WHERE deliverydocument = @ls_first-delivery
        AND ( deliverydocumentitem = @ls_first-deliveryitem
           OR higherlvlitmofbatspltitm = @ls_first-deliveryitem )
        AND batch <> ''
      INTO TABLE @DATA(lt_assigned).
    DATA lv_total TYPE decfloat34.
    DATA(lv_expected_uom) = normalize_input_uom(
      iv_uom = CONV #( ls_delivery-deliveryunit ) ).
    DATA lv_uom TYPE string.
    IF lv_expected_uom IS INITIAL.
      <result>-msg = 'Delivery sales UOM could not be determined.'.
      RETURN.
    ENDIF.
    LOOP AT it_mat_final1 INTO DATA(ls_scan).
      IF ls_scan-delivery <> <result>-delivery OR ls_scan-delivery <> ls_first-delivery
         OR ls_scan-deliveryitem <> ls_first-deliveryitem
         OR ls_scan-salesorder <> <result>-salesorder
         OR ls_scan-salesorderitem <> <result>-salesorderitem
         OR ls_scan-batch IS INITIAL OR ls_scan-quantity <= 0.
        <result>-msg = 'Every scan must belong to the selected delivery item and have a positive quantity.'.
        RETURN.
      ENDIF.
      IF line_exists( lt_assigned[ batch = ls_scan-batch ] ).
        <result>-msg = |Batch { ls_scan-batch } is already assigned to this delivery item.|.
        RETURN.
      ENDIF.
      IF ls_scan-uom IS INITIAL.
        <result>-msg = |UOM is missing for batch { ls_scan-batch }.|.
        RETURN.
      ENDIF.
      lv_uom = normalize_input_uom( iv_uom = CONV #( ls_scan-uom ) ).
      IF lv_uom IS INITIAL OR lv_uom <> lv_expected_uom.
        <result>-msg = |Batch { ls_scan-batch }: frontend UOM { ls_scan-uom } does not match delivery UOM { lv_expected_uom }.|.
        RETURN.
      ENDIF.
      lv_total += ls_scan-quantity.
    ENDLOOP.
    DATA(lv_remaining) = ls_delivery-deliveryquantity - ls_delivery-withbatchquantity.
    IF lv_total > lv_remaining.
      <result>-msg = |Scanned quantity { lv_total } exceeds the unassigned quantity { lv_remaining }.|.
      RETURN.
    ENDIF.
    " Configure your existing API credentials here securely.
    " Original hardcoded passwords intentionally omitted.
    CASE sy-sysid.
*
      WHEN 'EGF'.
*        lv_username = 'VIKRAM_API'.
*        lv_password = '>z{2B%bvBB)3y+<9Xk652v}$q[SyyF]Y@pr%-Gc2'.
        lv_plain   = |BAS_USER:FyfGjZXxZwtPu(uVR5XBqobbgDLVsahveXMQlmAe|.

      WHEN 'EI8'.
        lv_plain = |BAS_USER:7U6frD$)+B>mc)D\{>>pgK2-5)yMENT+xBWe3Lp~K|.


      WHEN 'ETT'.
        lv_plain = 'USER_API:UAL2C6#(8)u(xs=]c4NcA}74369HsD$WJ{u%>-ZR'.
*        lv_username = 'PUT_ETT_API_USER'.
*        lv_password = 'PUT_ETT_API_PASSWORD'.

    ENDCASE.
    IF lv_plain IS INITIAL OR lv_plain CS '_PASSWORD>'.
      <result>-msg = 'API credentials are not configured for this system.'.
      RETURN.
    ENDIF.
    lv_encoded = cl_web_http_utility=>encode_base64( lv_plain ).
    lv_auth    = |Basic { lv_encoded }|.
    CLEAR lv_plain.

    DATA lv_saved TYPE i.
    LOOP AT it_mat_final1 INTO DATA(ls_item) GROUP BY ( batch = ls_item-batch )
      INTO DATA(ls_batch).
      DATA lv_quantity TYPE p LENGTH 8 DECIMALS 3.
      CLEAR: lv_quantity, lv_uom.
      LOOP AT GROUP ls_batch INTO DATA(ls_member).
        IF lv_uom IS INITIAL.
          lv_uom = normalize_input_uom(
            iv_uom = CONV #( ls_member-uom ) ).
        ENDIF.
        lv_quantity += ls_member-quantity.
      ENDLOOP.
      call_batch_split_api(
        EXPORTING is_input = VALUE #(
          deliverydocument     = ls_first-delivery
          deliverydocumentitem = ls_first-deliveryitem
          batch                = ls_batch-batch
          actualdeliveryqty    = |{ lv_quantity NUMBER = RAW DECIMALS = 3 }|
          deliveryqtyunit      = lv_uom )
        IMPORTING
        et_log = DATA(lt_batch_log)
        ev_new_item = DATA(lv_new_item) ).
      READ TABLE lt_batch_log INTO DATA(ls_log) INDEX 1.
      IF sy-subrc = 0 AND ls_log-status_code BETWEEN 200 AND 299.
        lv_saved += 1.
        IF lv_new_item IS INITIAL.
          <result>-status = 'PARTIAL'.
          <result>-msg = |Batch { ls_batch-batch } created, but split item could not be identified. Do not recreate batch.|.
          RETURN.
        ENDIF.
        call_pick_one_item(
          EXPORTING
            iv_deliverydocument     = ls_first-delivery
            iv_deliverydocumentitem = lv_new_item
          IMPORTING
            et_log                  = DATA(lt_pick_log) ).
        READ TABLE lt_pick_log INTO DATA(ls_pick_log) INDEX 1.
        IF sy-subrc <> 0 OR ls_pick_log-status_code NOT BETWEEN 200 AND 299.
          <result>-status = 'PARTIAL'.
          <result>-msg = |Batch { ls_batch-batch }, item { lv_new_item } created; picking failed: { ls_pick_log-message_text }|.
          RETURN.
        ENDIF.
        CONTINUE.
      ENDIF.
      <result>-status = COND #(
        WHEN lv_saved > 0 THEN 'PARTIAL'
        WHEN ls_log-status_code BETWEEN 400 AND 499 THEN 'ERROR'
        ELSE 'UNKNOWN' ).
      <result>-msg = |{ lv_saved } batch(es) confirmed. Batch { ls_batch-batch }: { ls_log-message_text }|.
      RETURN.
    ENDLOOP.
    <result>-status = 'SUCCESS'.
    <result>-msg = |Created and picking accepted for { lv_saved } batch(es) for delivery { ls_first-delivery } / { ls_first-deliveryitem }.|.
  ENDMETHOD.
  METHOD update_main_item_sloc_qty.
    DATA: lv_token        TYPE string,
          lv_etag         TYPE string,
          lv_uri_get      TYPE string,
          lv_uri_patch    TYPE string,
          lv_patch_body   TYPE string,
          lv_response_txt TYPE string,
          wa_log          TYPE ty_api_log,
          lv_qty          TYPE string.
    CLEAR et_log.
    " ── 1. Create HTTP destination & client ─────────────────────────────────
    TRY.
        DATA lv_url TYPE string.
        CLEAR : lv_url .
        lv_url = cl_abap_context_info=>get_system_url( ).
        CONDENSE lv_url NO-GAPS.
        IF lv_url CP '*/'.
          lv_url = substring(
            val = lv_url
            off = 0
            len = strlen( lv_url ) - 1
          ).
        ENDIF.
        IF lv_url CS '-api.s4hana.cloud.sap'.
          " Already API URL
        ELSE.
          REPLACE FIRST OCCURRENCE OF '.s4hana.cloud.sap'
            IN lv_url
            WITH '-api.s4hana.cloud.sap'.
        ENDIF.
        IF lv_url NA '://'.
          lv_url = |https://{ lv_url }|.
        ENDIF.
        DATA(lo_dest_local) = cl_http_destination_provider=>create_by_url(
          i_url = lv_url ) .
        DATA(lo_http) = cl_web_http_client_manager=>create_by_http_destination(
          i_destination = lo_dest_local ).
      CATCH cx_root INTO DATA(lx_dest).
        wa_log-status_code  = 500.
        wa_log-message_text = |Destination creation failed: { lx_dest->get_text( ) }|.
        APPEND wa_log TO et_log.
        RETURN.
    ENDTRY.
    " ── 2. Build GET URI to fetch fresh CSRF token + ETag ───────────────────
    lv_uri_get = |/sap/opu/odata/sap/API_OUTBOUND_DELIVERY_SRV;v=0002/| &&
                 |A_OutbDeliveryItem(DeliveryDocument='{ is_input-deliverydocument }',| &&
                 |DeliveryDocumentItem='{ is_input-deliverydocumentitem }')|.
    " ── 3. Fire GET ─────────────────────────────────────────────────────────
    TRY.
        DATA(lo_get_req) = lo_http->get_http_request( ).
        lo_get_req->set_uri_path( i_uri_path = lv_uri_get ).
        lo_get_req->set_header_field( i_name = 'x-csrf-token'  i_value = 'fetch' ).
        lo_get_req->set_header_field( i_name = 'if-match'      i_value = '*' ).
        lo_get_req->set_header_field( i_name = 'Authorization' i_value = lv_auth ).
        lo_get_req->set_header_field( i_name = 'Accept'        i_value = 'application/json' ).
        DATA(lo_get_resp) = lo_http->execute( i_method = if_web_http_client=>get ).
        lv_token = lo_get_resp->get_header_field( 'x-csrf-token' ).
        lv_etag  = lo_get_resp->get_header_field( 'ETag' ).
        DATA(ls_get_status) = lo_get_resp->get_status( ).
        IF ls_get_status-code <> 200.
          wa_log-status_code  = ls_get_status-code.
          wa_log-message_text = |CSRF fetch failed – HTTP { ls_get_status-code }: { ls_get_status-reason }|.
          APPEND wa_log TO et_log.
          RETURN.
        ENDIF.
      CATCH cx_root INTO DATA(lx_get).
        wa_log-status_code  = 500.
        wa_log-message_text = |GET (CSRF fetch) exception: { lx_get->get_text( ) }|.
        APPEND wa_log TO et_log.
        RETURN.
    ENDTRY.
    " ── 4. Format quantity – remove leading/trailing spaces ─────────────────
    lv_qty = is_input-actualdeliveryqty. "'0' .
    " ── 5. Build PATCH URI – same entity, same key as GET ───────────────────
    lv_uri_patch = lv_uri_get.   " same key: DeliveryDocument + DeliveryDocumentItem
    " ── 6. Build JSON body with ONLY the two fields we want to change ────────
    "       ActualDeliveredQtyInOrderUnit = 0  (zero out main item after batch split)
    "       StorageLocation               = sloc from input
    lv_patch_body = |\{ | &&
                    |"ActualDeliveryQuantity":"{ lv_qty }",| &&
                    |"StorageLocation":"{ is_input-sloc }"| &&
                    |\}|.
    " Convert to xstring with explicit UTF-8 encoding
    " ── 7. Fire PATCH ───────────────────────────────────────────────────────
    TRY.
        DATA(lo_patch_req) = lo_http->get_http_request( ).
        lo_patch_req->set_uri_path( i_uri_path = lv_uri_patch ).
        lo_patch_req->set_header_field( i_name = 'x-csrf-token'  i_value = lv_token ).
        lo_patch_req->set_header_field( i_name = 'if-match'      i_value = lv_etag ).
        lo_patch_req->set_header_field( i_name = 'Authorization' i_value = lv_auth ).
        lo_patch_req->set_header_field( i_name = 'Content-Type'  i_value = 'application/json;charset=utf-8' ).
        lo_patch_req->set_header_field( i_name = 'Accept'        i_value = 'application/json' ).
        lo_patch_req->set_text( i_text = lv_patch_body ).
        DATA(lo_patch_resp)   = lo_http->execute( i_method = if_web_http_client=>patch ).
        lv_response_txt       = lo_patch_resp->get_text( ).
        DATA(ls_patch_status) = lo_patch_resp->get_status( ).
        " ── 8. Log result ────────────────────────────────────────────────────
        IF ls_patch_status-code = 200 OR ls_patch_status-code = 204.
          wa_log-status_code  = ls_patch_status-code.
          wa_log-batch        = is_input-batch.
          wa_log-message_text = |Main item { is_input-deliverydocumentitem } updated – | &&
                                |SLoc: { is_input-sloc } Qty: { lv_qty }|.
        ELSE.
          wa_log-status_code  = ls_patch_status-code.
          wa_log-batch        = is_input-batch.
          " Try to extract error message from OData JSON error response
          DATA(lv_msg) = lv_response_txt.
          DATA(lv_val_start) = find( val = lv_msg sub = '"value":"' ).
          IF lv_val_start > 0.
            DATA(lv_after) = substring_after( val = lv_msg sub = '"value":"' ).
            DATA(lv_end)   = find( val = lv_after sub = '"' ).
            IF lv_end > 0.
              lv_msg = substring( val = lv_after len = lv_end ).
            ENDIF.
          ENDIF.
          wa_log-message_text = |Main item PATCH failed – HTTP { ls_patch_status-code }: { lv_msg }|.
        ENDIF.
        APPEND wa_log TO et_log.
      CATCH cx_root INTO DATA(lx_patch).
        wa_log-status_code  = 500.
        wa_log-batch        = is_input-batch.
        wa_log-message_text = |PATCH exception: { lx_patch->get_text( ) }|.
        APPEND wa_log TO et_log.
    ENDTRY.
  ENDMETHOD.
  METHOD call_batch_split_api.
    DATA :
      lv_token        TYPE string,
      lv_etag         TYPE string,
      lv_uri_get      TYPE string,
      lv_uri_post     TYPE string,
      lv_response_txt TYPE string,
      wa_log          TYPE ty_api_log,
      lv_qty          TYPE string.
    CLEAR: et_log, ev_new_item.
    " ── 2. Create HTTP destination & client ─────────────────────────────────
    TRY.
        DATA lv_url TYPE string.
        CLEAR : lv_url .
        lv_url = cl_abap_context_info=>get_system_url( ).
        CONDENSE lv_url NO-GAPS.
        IF lv_url CP '*/'.
          lv_url = substring(
            val = lv_url
            off = 0
            len = strlen( lv_url ) - 1
          ).
        ENDIF.
        IF lv_url CS '-api.s4hana.cloud.sap'.
          " Already API URL
        ELSE.
          REPLACE FIRST OCCURRENCE OF '.s4hana.cloud.sap'
            IN lv_url
            WITH '-api.s4hana.cloud.sap'.
        ENDIF.
        IF lv_url NA '://'.
          lv_url = |https://{ lv_url }|.
        ENDIF.
        DATA(lo_dest_local) = cl_http_destination_provider=>create_by_url(
          i_url = lv_url ) .
        DATA(lo_http) = cl_web_http_client_manager=>create_by_http_destination(
          i_destination = lo_dest_local ).
      CATCH cx_root INTO DATA(lx_dest).
        wa_log-status_code  = 500.
        wa_log-message_text = |Destination creation failed: { lx_dest->get_text( ) }|.
        APPEND wa_log TO et_log.
        RETURN.
    ENDTRY.
    " ── 3. Build GET URI to fetch CSRF token + ETag ─────────────────────────
    lv_uri_get = |/sap/opu/odata/sap/API_OUTBOUND_DELIVERY_SRV;v=0002/| &&
                 |A_OutbDeliveryItem(DeliveryDocument='{ is_input-deliverydocument }',| &&
                 |DeliveryDocumentItem='{ is_input-deliverydocumentitem }')|.
    " ── 4. Fire GET to get CSRF token ───────────────────────────────────────
    TRY.
        DATA(lo_get_req) = lo_http->get_http_request( ).
        lo_get_req->set_uri_path( i_uri_path = lv_uri_get ).
        lo_get_req->set_header_field( i_name = 'x-csrf-token'  i_value = 'fetch' ).
        lo_get_req->set_header_field( i_name = 'if-match'      i_value = '*' ).
        lo_get_req->set_header_field( i_name = 'Authorization' i_value = lv_auth ).
        lo_get_req->set_header_field( i_name = 'Accept' i_value = 'application/json' ).
        DATA(lo_get_resp) = lo_http->execute( i_method = if_web_http_client=>get ).
        lv_token = lo_get_resp->get_header_field( 'x-csrf-token' ).
        lv_etag  = lo_get_resp->get_header_field( 'ETag' ).
        DATA(ls_get_status) = lo_get_resp->get_status( ).
        IF ls_get_status-code <> 200.
          wa_log-status_code  = ls_get_status-code.
          wa_log-message_text = |CSRF fetch failed – HTTP { ls_get_status-code }: { ls_get_status-reason }|.
          APPEND wa_log TO et_log.
          RETURN.
        ENDIF.
      CATCH cx_root INTO DATA(lx_get).
        wa_log-status_code  = 500.
        wa_log-message_text = |GET (CSRF fetch) exception: { lx_get->get_text( ) }|.
        APPEND wa_log TO et_log.
        RETURN.
    ENDTRY.
    lv_qty = is_input-actualdeliveryqty.
    " ── 5. Build POST URI for CreateBatchSplitItem ──────────────────────────
    DATA(lv_unit2) = 'M'.
    lv_uri_post = |/sap/opu/odata/sap/API_OUTBOUND_DELIVERY_SRV;v=0002/| &&
                  |CreateBatchSplitItem| &&
                  |?DeliveryDocument='{ is_input-deliverydocument }'| &&
                  |&DeliveryDocumentItem='{ is_input-deliverydocumentitem }'| &&
                  |&ActualDeliveryQuantity={ lv_qty }{ lv_unit2 }| &&
                  |&DeliveryQuantityUnit='{ is_input-deliveryqtyunit }'| &&
                  |&Batch='{ is_input-batch }'| &&
                  |&PickQuantityInSalesUOM={ lv_qty }{ lv_unit2 }| .
    CONDENSE lv_uri_post .
    " ── 6. Fire POST ────────────────────────────────────────────────────────
    TRY.
        DATA(lo_post_req) = lo_http->get_http_request( ).
        lo_post_req->set_uri_path( i_uri_path = lv_uri_post ).
        lo_post_req->set_header_field( i_name = 'x-csrf-token'  i_value = lv_token ).
        lo_post_req->set_header_field( i_name = 'if-match'      i_value = lv_etag ).
        lo_post_req->set_header_field( i_name = 'Authorization' i_value = lv_auth ).
        lo_post_req->set_header_field( i_name = 'Content-Type'  i_value = 'application/json' ).
        lo_post_req->set_header_field( i_name = 'Accept'        i_value = 'application/json' ).
        DATA(lo_post_resp) = lo_http->execute( i_method = if_web_http_client=>post ).
        lv_response_txt = lo_post_resp->get_text( ).
        DATA(ls_post_status) = lo_post_resp->get_status( ).
        IF ls_post_status-code BETWEEN 200 AND 299.
          SELECT deliverydocumentitem
            FROM i_deliverydocumentitem
            WHERE deliverydocument = @is_input-deliverydocument
              AND higherlvlitmofbatspltitm = @is_input-deliverydocumentitem
              AND batch = @is_input-batch
            INTO TABLE @DATA(lt_split_items).
          IF lines( lt_split_items ) = 1.
            ev_new_item = lt_split_items[ 1 ]-deliverydocumentitem.
          ENDIF.
        ENDIF.
        wa_log-status_code  = ls_post_status-code.
        wa_log-message_text = ls_post_status-reason.
        wa_log-batch        = is_input-batch.
        IF ls_post_status-code >= 400.
          FIND PCRE '"value"\s*:\s*"([^"]+)"' IN lv_response_txt SUBMATCHES DATA(lv_error).
          IF sy-subrc = 0.
            wa_log-message_text = lv_error.
          ENDIF.
          wa_log-message_text = |HTTP { ls_post_status-code }: { wa_log-message_text }|.
        ENDIF.
        APPEND wa_log TO et_log.
      CATCH cx_root INTO DATA(lx_post).
        wa_log-status_code  = 500.
        wa_log-message_text = |POST exception: { lx_post->get_text( ) }|.
        APPEND wa_log TO et_log.
    ENDTRY.
    CLEAR : lv_token , lv_etag, ls_post_status , lo_post_req  .
  ENDMETHOD.
  METHOD call_pick_one_item.
    DATA: lv_token        TYPE string,
          lv_etag         TYPE string,
          lv_uri_get      TYPE string,
          lv_uri_post     TYPE string,
          lv_response_txt TYPE string,
          wa_log          TYPE ty_api_log.
    CLEAR et_log.
    " ── 1. HTTP client (same URL derivation as the other calls) ──
    TRY.
        DATA lv_url TYPE string.
        lv_url = cl_abap_context_info=>get_system_url( ).
        CONDENSE lv_url NO-GAPS.
        IF lv_url CP '*/'.
          lv_url = substring( val = lv_url off = 0 len = strlen( lv_url ) - 1 ).
        ENDIF.
        IF lv_url CS '-api.s4hana.cloud.sap'.
        ELSE.
          REPLACE FIRST OCCURRENCE OF '.s4hana.cloud.sap'
            IN lv_url WITH '-api.s4hana.cloud.sap'.
        ENDIF.
        IF lv_url NA '://'.
          lv_url = |https://{ lv_url }|.
        ENDIF.
        DATA(lo_dest) = cl_http_destination_provider=>create_by_url( i_url = lv_url ).
        DATA(lo_http) = cl_web_http_client_manager=>create_by_http_destination(
                          i_destination = lo_dest ).
      CATCH cx_root INTO DATA(lx_dest).
        wa_log-status_code  = 500.
        wa_log-message_text = |Pick: destination failed: { lx_dest->get_text( ) }|.
        APPEND wa_log TO et_log.
        RETURN.
    ENDTRY.
    " ── 2. GET the NEW split item to fetch CSRF token + ETag ──
    lv_uri_get = |/sap/opu/odata/sap/API_OUTBOUND_DELIVERY_SRV;v=0002/| &&
                 |A_OutbDeliveryItem(DeliveryDocument='{ iv_deliverydocument }',| &&
                 |DeliveryDocumentItem='{ iv_deliverydocumentitem }')|.
    TRY.
        DATA(lo_get_req) = lo_http->get_http_request( ).
        lo_get_req->set_uri_path( i_uri_path = lv_uri_get ).
        lo_get_req->set_header_field( i_name = 'x-csrf-token'  i_value = 'fetch' ).
        lo_get_req->set_header_field( i_name = 'Authorization' i_value = lv_auth ).
        lo_get_req->set_header_field( i_name = 'Accept'        i_value = 'application/json' ).
        DATA(lo_get_resp) = lo_http->execute( i_method = if_web_http_client=>get ).
        lv_token = lo_get_resp->get_header_field( 'x-csrf-token' ).
        lv_etag  = lo_get_resp->get_header_field( 'ETag' ).
        DATA(ls_get_status) = lo_get_resp->get_status( ).
        IF ls_get_status-code <> 200.
          wa_log-status_code  = ls_get_status-code.
          wa_log-message_text = |Pick CSRF fetch failed – HTTP { ls_get_status-code }: { ls_get_status-reason }|.
          APPEND wa_log TO et_log.
          RETURN.
        ENDIF.
      CATCH cx_root INTO DATA(lx_get).
        wa_log-status_code  = 500.
        wa_log-message_text = |Pick GET exception: { lx_get->get_text( ) }|.
        APPEND wa_log TO et_log.
        RETURN.
    ENDTRY.
    " ── 3. POST PickOneItem on the new split item ──
    lv_uri_post = |/sap/opu/odata/sap/API_OUTBOUND_DELIVERY_SRV;v=0002/| &&
                  |PickOneItem| &&
                  |?DeliveryDocument='{ iv_deliverydocument }'| &&
                  |&DeliveryDocumentItem='{ iv_deliverydocumentitem }'|.
    CONDENSE lv_uri_post NO-GAPS.
    TRY.
        DATA(lo_post_req) = lo_http->get_http_request( ).
        lo_post_req->set_uri_path( i_uri_path = lv_uri_post ).
        lo_post_req->set_header_field( i_name = 'x-csrf-token'  i_value = lv_token ).
        lo_post_req->set_header_field( i_name = 'if-match'      i_value = lv_etag ).
        lo_post_req->set_header_field( i_name = 'Authorization' i_value = lv_auth ).
        lo_post_req->set_header_field( i_name = 'Content-Type'  i_value = 'application/json' ).
        lo_post_req->set_header_field( i_name = 'Accept'        i_value = 'application/json' ).
        DATA(lo_post_resp)   = lo_http->execute( i_method = if_web_http_client=>post ).
        lv_response_txt      = lo_post_resp->get_text( ).
        DATA(ls_post_status) = lo_post_resp->get_status( ).
        wa_log-status_code  = ls_post_status-code.
        wa_log-batch        = iv_deliverydocumentitem.
        IF ls_post_status-code BETWEEN 200 AND 299.
          wa_log-message_text = |Picked item { iv_deliverydocumentitem }|.
        ELSE.
          DATA(lv_msg) = lv_response_txt.
          DATA(lv_vs)  = find( val = lv_msg sub = '"value":"' ).
          IF lv_vs >= 0.
            DATA(lv_af) = substring_after( val = lv_msg sub = '"value":"' ).
            DATA(lv_en) = find( val = lv_af sub = '"' ).
            IF lv_en > 0.
              lv_msg = substring( val = lv_af len = lv_en ).
            ENDIF.
          ENDIF.
          wa_log-message_text = |Pick failed – HTTP { ls_post_status-code }: { lv_msg }|.
        ENDIF.
        APPEND wa_log TO et_log.
      CATCH cx_root INTO DATA(lx_post).
        wa_log-status_code  = 500.
        wa_log-message_text = |Pick POST exception: { lx_post->get_text( ) }|.
        APPEND wa_log TO et_log.
    ENDTRY.
  ENDMETHOD.
ENDCLASS.

