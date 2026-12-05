CLASS zcl_delv_parallel1 DEFINITION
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

    TYPES: BEGIN OF ty_dispatch_sales,
             id              TYPE sysuuid_x16,
             salesorder      TYPE c LENGTH 10,
             salesorderitem  TYPE posnr, "c LENGTH 6,
             product         TYPE c LENGTH 40,
             delivery        TYPE c LENGTH 10,
             deliveryitem    TYPE posnr,
             msg             TYPE c LENGTH 255,
             created_by      TYPE abp_creation_user,
             created_at      TYPE abp_creation_tstmpl,
             last_changed_by TYPE abp_locinst_lastchange_user,
             last_changed_at TYPE abp_locinst_lastchange_tstmpl,
           END OF ty_dispatch_sales.

    TYPES: BEGIN OF ty_dis_sale_itm,
             id1            TYPE sysuuid_x16,
             id             TYPE sysuuid_x16,
             salesorder     TYPE c LENGTH 10,
             salesorderitem TYPE c LENGTH 6,
             product        TYPE c LENGTH 40,
             color          TYPE c LENGTH 20,
             zsize          TYPE c LENGTH 20,
             plant          TYPE c LENGTH 4,
             order_qty      TYPE p LENGTH 13 DECIMALS 3,
             available_qty  TYPE p LENGTH 13 DECIMALS 3,
             pending_qty    TYPE p LENGTH 13 DECIMALS 3,
             dis_qty        TYPE p LENGTH 13 DECIMALS 3,
             customer       TYPE c LENGTH 10,
             customer_name  TYPE c LENGTH 80,
             sales_org      TYPE c LENGTH 4,
             zwbqty         TYPE p LENGTH 13 DECIMALS 3,
             zwobqty        TYPE p LENGTH 13 DECIMALS 3,
             zqty           TYPE p LENGTH 13 DECIMALS 3,
           END OF ty_dis_sale_itm.
    TYPES: BEGIN OF ty_api_log,
             batch        TYPE charg_d,
             status_code  TYPE i,
             message_text TYPE string,
           END OF ty_api_log.
    TYPES tt_api_log TYPE TABLE OF ty_api_log WITH EMPTY KEY.
    DATA : it_batchsplit_log TYPE tt_api_log,
           wa_batchsplit_log LIKE LINE OF it_batchsplit_log,
           wa_split_input    TYPE ty_batch_split_input.
    TYPES it_hdr TYPE STANDARD TABLE OF ty_dispatch_sales.
    DATA: it_mat_final  TYPE TABLE OF ty_dispatch_sales. "
    DATA : wa_final TYPE it_hdr.
    TYPES it_itm TYPE STANDARD TABLE OF ty_dis_sale_itm. "zscanned_items WITH EMPTY KEY. "zdispatch_delv
    DATA: it_mat_final1  TYPE it_itm.
    INTERFACES if_serializable_object.
    INTERFACES if_abap_parallel.
    DATA: lv_delv TYPE i_outbounddeliverytp-outbounddelivery.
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
    TYPES:     tt_log         TYPE TABLE OF ty_result WITH EMPTY KEY.
    METHODS constructor
      IMPORTING
        lt_mat_details  TYPE it_hdr
        lt_mat_details1 TYPE it_itm.

    METHODS update_main_item_sloc_qty
      IMPORTING
        is_input TYPE ty_batch_split_input
      EXPORTING
        et_log   TYPE tt_api_log.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.



CLASS ZCL_DELV_PARALLEL1 IMPLEMENTATION.


  METHOD constructor.

    it_mat_final =  lt_mat_details.
    it_mat_final1 = lt_mat_details1.
  ENDMETHOD.


   METHOD if_abap_parallel~do.

    READ TABLE it_mat_final INTO DATA(wa_final) INDEX 1.

    SELECT *
   FROM i_salesdocumentitem
   WITH PRIVILEGED ACCESS
   FOR ALL ENTRIES IN @it_mat_final
   WHERE salesdocument = @it_mat_final-salesorder  "wa_final-salesorder
    AND  salesdocumentitem  = @it_mat_final-salesorderitem  "wa_final-salesorderitem
   INTO TABLE @DATA(it_soitem).
    IF it_soitem[] IS NOT INITIAL.

      READ TABLE it_soitem INTO DATA(wa_soitem) WITH KEY salesdocument = wa_final-salesorder .
    ENDIF.

    SELECT * FROM i_salesorderschedulelinetp
     FOR ALL ENTRIES IN @it_soitem
     WHERE salesorder = @it_soitem-salesdocument
     AND   salesorderitem = @it_soitem-salesdocumentitem
     AND   confirmeddeliverydate IS NOT INITIAL
     INTO TABLE @DATA(it_schedule).

    READ TABLE it_schedule INTO DATA(wa_schedule) INDEX 1.

    MODIFY ENTITIES OF i_outbounddeliverytp
        FORWARDING PRIVILEGED
        ENTITY outbounddelivery
        EXECUTE createdlvfromsalesdocument
         FROM VALUE #(
         ( %cid = 'DLV001'
         %param = VALUE #(
         %control = VALUE #(
         shippingpoint = if_abap_behv=>mk-on
         deliveryselectiondate = if_abap_behv=>mk-on
         deliverydocumenttype = if_abap_behv=>mk-on )
         shippingpoint = wa_soitem-shippingpoint "wa_so-Plant
         deliveryselectiondate = wa_schedule-confirmeddeliverydate "cl_abap_context_info=>get_system_date( ) "wa_schedule-confirmeddeliverydate
         deliverydocumenttype = 'LF'
         _referencesddocumentitem = VALUE #(
*            FOR ls_item IN it_sodata
         FOR ls_soitem IN it_mat_final
         ( %control = VALUE #(
         referencesddocument = if_abap_behv=>mk-on
         referencesddocumentitem = if_abap_behv=>mk-on )
         referencesddocument = ls_soitem-salesorder
         referencesddocumentitem = ls_soitem-salesorderitem
          ) ) ) ) )
            MAPPED   DATA(ls_mapped)
        REPORTED DATA(ls_reported)
        FAILED   DATA(ls_failed).

*          IF ls_reported IS NOT INITIAL.
*      "Delivery creation failed during commit
*      RETURN.
*    ELSE.

    IF ls_failed IS NOT INITIAL.
      LOOP AT ls_reported-outbounddelivery ASSIGNING FIELD-SYMBOL(<fs_msg_reported>).
        DATA(lv_reported) = <fs_msg_reported>-%msg->if_message~get_longtext( ).
*          IF <fs_commit_reported>-outbounddelivery IS NOT INITIAL.
**              lv_item_counter = 20.
*            lv_delv =   <fs_commit_reported>-outbounddelivery .
*
*
*          ENDIF.
      ENDLOOP.
      LOOP AT it_mat_final ASSIGNING FIELD-SYMBOL(<fs_final1>).
        <fs_final1>-msg = lv_reported.
      ENDLOOP.
      return.
    ENDIF.


    COMMIT ENTITIES BEGIN
 RESPONSE OF i_outbounddeliverytp
 FAILED   DATA(lt_commit_failed)
 REPORTED DATA(lt_commit_reported).


    IF lt_commit_failed IS NOT INITIAL.
      "Delivery creation failed during commit
      RETURN.
    ELSE.

      IF lt_commit_reported IS NOT INITIAL.
        LOOP AT lt_commit_reported-outbounddelivery ASSIGNING FIELD-SYMBOL(<fs_commit_reported>).
          DATA(lv_text) = <fs_commit_reported>-%msg->if_message~get_text( ).
          IF <fs_commit_reported>-outbounddelivery IS NOT INITIAL.
*              lv_item_counter = 20.
            lv_delv =   <fs_commit_reported>-outbounddelivery .


          ENDIF.
        ENDLOOP.
        LOOP AT it_mat_final ASSIGNING FIELD-SYMBOL(<fs_final>).
          <fs_final>-delivery = lv_delv.
          <fs_final>-msg = lv_text.
        ENDLOOP.
      ENDIF.
    ENDIF.
    COMMIT ENTITIES END.

    SELECT outbounddelivery,
           outbounddeliveryitem,
           referencesddocument,
           referencesddocumentitem
      FROM i_outbounddeliveryitem
      WHERE outbounddelivery = @lv_delv
      INTO TABLE @DATA(lt_delv_items).

    IF lt_delv_items IS INITIAL.
      RETURN.
    ELSE.
      LOOP AT it_mat_final ASSIGNING <fs_final> .
        READ TABLE lt_delv_items INTO DATA(ls_delv_item2) WITH KEY referencesddocument = <fs_final>-salesorder referencesddocumentitem = <fs_final>-salesorderitem .
        IF sy-subrc IS INITIAL.
          <fs_final>-deliveryitem = ls_delv_item2-outbounddeliveryitem.

        ENDIF.
      ENDLOOP.
    ENDIF.

    CASE sy-sysid.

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

    lv_encoded = cl_web_http_utility=>encode_base64( lv_plain ).
    lv_auth    = |Basic { lv_encoded }|.

    READ TABLE it_schedule INTO DATA(wa_s1) INDEX 1.

    READ TABLE it_mat_final1 INTO DATA(wa_final1) WITH KEY salesorder = wa_final-salesorder salesorderitem = wa_final-salesorderitem.
    IF sy-subrc = 0.

    ENDIF.
    LOOP AT it_mat_final1 INTO DATA(wa_final3).
*    LOOP AT lt_delv_items INTO DATA(ls_delv_item).
      CLEAR : wa_split_input, wa_final1 .
      READ TABLE lt_delv_items INTO DATA(ls_delv_item) WITH KEY referencesddocument = wa_final3-salesorder referencesddocumentitem = wa_final3-salesorderitem.

      wa_split_input-deliverydocument     = lv_delv.
      wa_split_input-deliverydocumentitem = ls_delv_item-outbounddeliveryitem.
      wa_split_input-sloc                 = 'FG01' ."wa_hdr-sloc.
      wa_split_input-actualdeliveryqty    =  wa_final3-zqty. "wa_s1-confdorderqtybymatlavailcheck.
      update_main_item_sloc_qty(
        EXPORTING
          is_input = wa_split_input
        IMPORTING
          et_log   = DATA(lt_main_update_log)
      ).
    ENDLOOP.
    " (Optional but recommended) log it
    LOOP AT lt_main_update_log INTO DATA(ls_main_log).
      APPEND VALUE #(
*          hdrid   = wa_hdr_n-headerid
        delv    = lv_delv
*          packno  = wa_hdr_n-packno
        status  = ls_main_log-status_code
        zerr_txt = ls_main_log-message_text
      ) TO it_log.
    ENDLOOP.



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
*          i_url = 'https://my433482-api.s4hana.cloud.sap' ).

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
    CONDENSE lv_qty NO-GAPS.
    lv_patch_body = |\{| &&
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
ENDCLASS.
