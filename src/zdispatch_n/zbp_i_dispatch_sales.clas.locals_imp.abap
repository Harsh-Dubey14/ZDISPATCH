CLASS lhc_zi_dispatch_sales DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.

    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      keys REQUEST requested_authorizations FOR zi_dispatch_sales RESULT result.

    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      REQUEST requested_authorizations FOR zi_dispatch_sales RESULT result.
    METHODS createdelivery FOR DETERMINE ON MODIFY
       keys FOR zi_dispatch_sales~createdelivery.
    METHODS createpgi FOR DETERMINE ON MODIFY
       keys FOR zi_dispatch_sales~createpgi.

ENDCLASS.

CLASS lhc_zi_dispatch_sales IMPLEMENTATION.

  METHOD get_instance_authorizations.
  ENDMETHOD.

  METHOD get_global_authorizations.
  ENDMETHOD.

  METHOD createdelivery.

    READ ENTITIES OF zi_dispatch_sales IN LOCAL MODE
      ENTITY zi_dispatch_sales
      ALL FIELDS
      WITH CORRESPONDING #( keys )
      RESULT DATA(lt_headers)
      FAILED DATA(lt_header_failed)
      REPORTED DATA(lt_header_reported).

    "------------------------------------------------------------
    "Read corresponding scanned items
    "------------------------------------------------------------
    READ ENTITIES OF zi_dispatch_sales IN LOCAL MODE
    ENTITY zi_dispatch_sales BY \_item   " <-- key change
    ALL FIELDS
    WITH CORRESPONDING #( keys )
    RESULT DATA(lt_items)
    FAILED DATA(lt_item_failed)
    REPORTED DATA(lt_item_reported).
*    READ ENTITIES OF zi_dispatch_sales IN LOCAL MODE
*      ENTITY zi_dis_sale_itm
*      ALL FIELDS
*      WITH CORRESPONDING #( keys )
*      RESULT DATA(lt_items)
*      FAILED DATA(lt_item_failed)
*      REPORTED DATA(lt_item_reported).


    READ TABLE lt_headers INTO DATA(wa_headers) INDEX 1.
    IF wa_headers-action = 'delivery'.
*    IF wa_headers-action = 'Delivery'.
      DATA(lo_proc) = NEW cl_abap_parallel( p_percentage = 30 ).
      DATA lt_parallel TYPE cl_abap_parallel=>t_in_inst_tab.


      INSERT NEW zcl_delv_parallel1(
        lt_mat_details = CORRESPONDING #( lt_headers )
        lt_mat_details1 = CORRESPONDING #( lt_items )
      ) INTO TABLE lt_parallel.


***      IF lt_parallel IS NOT INITIAL.
***        lo_proc->run_inst( EXPORTING p_in_tab = lt_parallel
***                                     p_debug  = abap_false
***                           IMPORTING p_out_tab = DATA(lt_finished1) ).
***
***        LOOP AT lt_finished1 INTO DATA(ls_finished).
***          DATA(lo_instance)  = CAST zcl_delv_parallel1( ls_finished-inst ).
***          DATA(lt_generated) = lo_instance->it_mat_final. "it_po_final.
***
***          READ TABLE lt_generated INTO DATA(w_g) INDEX 1.
***
***        ENDLOOP.
***
***        LOOP AT lt_headers ASSIGNING FIELD-SYMBOL(<fs_hdr>).
***          <fs_hdr>-delivery = w_g-delivery.
***          <fs_hdr>-msg      = w_g-msg.
***        ENDLOOP.
***
***        MODIFY ENTITIES OF zi_dispatch_sales IN LOCAL MODE
***         ENTITY zi_dispatch_sales
***         UPDATE FIELDS ( delivery msg )
***         WITH VALUE #( ( %tky       = wa_headers-%tky
***                         delivery   = w_g-delivery
***                         msg        = w_g-msg ) )
***         FAILED   DATA(lt_pgi_failed)
***         REPORTED DATA(lt_pgi_reported).
***      ENDIF.
      IF lt_parallel IS NOT INITIAL.

        lo_proc->run_inst(
          EXPORTING p_in_tab  = lt_parallel
                    p_debug   = abap_false
          IMPORTING p_out_tab = DATA(lt_finished1) ).

        " collect every result row from every instance
        DATA lt_update TYPE TABLE FOR UPDATE zi_dispatch_sales.

        LOOP AT lt_finished1 INTO DATA(ls_finished).
          DATA(lo_instance)  = CAST zcl_delv_parallel1( ls_finished-inst ).
          DATA(lt_generated) = lo_instance->it_mat_final.

          " one instance may return one or more rows — take them all
          LOOP AT lt_generated INTO DATA(w_g).

            " match this result back to its OWN header
            READ TABLE lt_headers INTO DATA(wa_match)
              WITH KEY salesorder     = w_g-salesorder
                       salesorderitem = w_g-salesorderitem
                       .   " adjust to w_g's actual keys

            IF sy-subrc = 0.

              INSERT VALUE #( %tky     = wa_match-%tky
                              delivery = w_g-delivery
                              deliveryitem = w_g-deliveryitem
                              msg      = w_g-msg
                               )
                INTO TABLE lt_update.
            ENDIF.

          ENDLOOP.
        ENDLOOP.

        " single MODIFY updating ALL records together
        MODIFY ENTITIES OF zi_dispatch_sales IN LOCAL MODE
          ENTITY zi_dispatch_sales
          UPDATE FIELDS ( delivery deliveryitem msg )
          WITH lt_update
          FAILED   DATA(lt_upd_failed)
          REPORTED DATA(lt_upd_reported).

      ENDIF.
    ENDIF.
  ENDMETHOD.

*  METHOD createpgi.
*
*    READ ENTITIES OF zi_dispatch_sales IN LOCAL MODE
*     ENTITY zi_dispatch_sales
*     ALL FIELDS
*     WITH CORRESPONDING #( keys )
*     RESULT DATA(lt_headers)
*     FAILED DATA(lt_header_failed)
*     REPORTED DATA(lt_header_reported).
*
*    READ TABLE lt_headers INTO DATA(wa_hdr) INDEX 1.
*    IF wa_hdr-action = 'pgi'.
*      TYPES: BEGIN OF ty_api_log,
*               batch        TYPE charg_d,
*               status_code  TYPE i,
*               message_text TYPE string,
*             END OF ty_api_log.
*
*      DATA: lv_token        TYPE string,
*            lv_uri_get      TYPE string,
*            lv_uri_post     TYPE string,
*            lv_response_txt TYPE string,
*            wa_log          TYPE ty_api_log.
*
**    CLEAR et_log.
*
*      TRY.
*
*          DATA lv_url TYPE string.
*          CLEAR : lv_url .
*          lv_url = cl_abap_context_info=>get_system_url( ).
*          CONDENSE lv_url NO-GAPS.
*
*          IF lv_url CP '*/'.
*            lv_url = substring(
*              val = lv_url
*              off = 0
*              len = strlen( lv_url ) - 1
*            ).
*          ENDIF.
*
*          IF lv_url CS '-api.s4hana.cloud.sap'.
*            " Already API URL
*          ELSE.
*            REPLACE FIRST OCCURRENCE OF '.s4hana.cloud.sap'
*              IN lv_url
*              WITH '-api.s4hana.cloud.sap'.
*          ENDIF.
*
*          IF lv_url NA '://'.
*            lv_url = |https://{ lv_url }|.
*          ENDIF.
*
**        rv_url = lv_url.
*          DATA(lo_dest_local) = cl_http_destination_provider=>create_by_url(
*            i_url = lv_url ).
*
*          DATA(lo_http) = cl_web_http_client_manager=>create_by_http_destination(
*            i_destination = lo_dest_local ).
*
*        CATCH cx_root INTO DATA(lx_dest).
*          wa_log-status_code  = 500.
*          wa_log-message_text = |Destination creation failed: { lx_dest->get_text( ) }|.
**        APPEND wa_log TO et_log.
*          RETURN.
*      ENDTRY.
*      DATA : lv_auth    TYPE string.
*      DATA : lv_plain TYPE string.
*      DATA:
*            lv_encoded TYPE string.
*      CASE sy-sysid.
*
*        WHEN 'EGF'.
**        lv_username = 'VIKRAM_API'.
**        lv_password = '>z{2B%bvBB)3y+<9Xk652v}$q[SyyF]Y@pr%-Gc2'.
*          lv_plain   = |BAS_USER:FyfGjZXxZwtPu(uVR5XBqobbgDLVsahveXMQlmAe|.
*
*        WHEN 'EI8'.
*          lv_plain = |BAS_USER:7U6frD$)+B>mc)D\{>>pgK2-5)yMENT+xBWe3Lp~K|.
*
*
*        WHEN 'ETT'.
*          lv_plain = 'USER_API:UAL2C6#(8)u(xs=]c4NcA}74369HsD$WJ{u%>-ZR'.
**        lv_username = 'PUT_ETT_API_USER'.
**        lv_password = 'PUT_ETT_API_PASSWORD'.
*
*      ENDCASE.
*
*      lv_encoded = cl_web_http_utility=>encode_base64( lv_plain ).
*      lv_auth    = |Basic { lv_encoded }|.
*      " ── 1. GET delivery header to fetch CSRF token ──────────────────────────
*      lv_uri_get = |/sap/opu/odata/sap/API_OUTBOUND_DELIVERY_SRV;v=0002/| &&
*                   |A_OutbDeliveryHeader('{ wa_hdr-delivery }')|.
*
*      TRY.
*          DATA(lo_get_req) = lo_http->get_http_request( ).
*          lo_get_req->set_uri_path( i_uri_path = lv_uri_get ).
*          lo_get_req->set_header_field( i_name = 'x-csrf-token'  i_value = 'fetch' ).
*          lo_get_req->set_header_field( i_name = 'Authorization' i_value = lv_auth ).
*          lo_get_req->set_header_field( i_name = 'Accept'        i_value = 'application/json' ).
*
*          DATA(lo_get_resp) = lo_http->execute( i_method = if_web_http_client=>get ).
*          lv_token = lo_get_resp->get_header_field( 'x-csrf-token' ).
*          DATA(lv_etag)  = lo_get_resp->get_header_field( 'ETag' ).
*
*          DATA(ls_get_status) = lo_get_resp->get_status( ).
*          IF ls_get_status-code <> 200.
*            wa_log-status_code  = ls_get_status-code.
*            wa_log-message_text = |PGI – CSRF fetch failed: HTTP { ls_get_status-code } { ls_get_status-reason }|.
**          APPEND wa_log TO et_log.
*            RETURN.
*          ENDIF.
*
*        CATCH cx_root INTO DATA(lx_get).
*          wa_log-status_code  = 500.
*          wa_log-message_text = |PGI – GET exception: { lx_get->get_text( ) }|.
**        APPEND wa_log TO et_log.
*          RETURN.
*      ENDTRY.
*
*      " ── 2. POST to PostGoodsIssue function import ───────────────────────────
*      lv_uri_post = |/sap/opu/odata/sap/API_OUTBOUND_DELIVERY_SRV;v=0002/| &&
*                    |PostGoodsIssue?DeliveryDocument='{ wa_hdr-delivery }'|.
*
*      TRY.
*          DATA(lo_post_req) = lo_http->get_http_request( ).
*          lo_post_req->set_uri_path( i_uri_path = lv_uri_post ).
*          lo_post_req->set_header_field( i_name = 'x-csrf-token'  i_value = lv_token ).
*          lo_post_req->set_header_field( i_name = 'Authorization' i_value = lv_auth ).
*          lo_post_req->set_header_field( i_name = 'Content-Type'  i_value = 'application/json' ).
*          lo_post_req->set_header_field( i_name = 'Accept'        i_value = 'application/json' ).
*          lo_post_req->set_header_field( i_name = 'if-match'      i_value = lv_etag ).
*
*          DATA(lo_post_resp)   = lo_http->execute( i_method = if_web_http_client=>post ).
*          lv_response_txt      = lo_post_resp->get_text( ).
*          DATA(ls_post_status) = lo_post_resp->get_status( ).
*
*          IF ls_post_status-code = 200 OR ls_post_status-code = 201.
*            wa_log-status_code  = ls_post_status-code.
*            wa_log-message_text = |PGI posted successfully for delivery { wa_hdr-delivery }|.
*          ELSE.
*            DATA(lv_msg) = lv_response_txt.
*            DATA(lv_val_start) = find( val = lv_msg sub = '"value":"' ).
*            IF lv_val_start > 0.
*              DATA(lv_after) = substring_after( val = lv_msg sub = '"value":"' ).
*              DATA(lv_end)   = find( val = lv_after sub = '"' ).
*              IF lv_end > 0.
*                lv_msg = substring( val = lv_after len = lv_end ).
*              ENDIF.
*            ENDIF.
*            wa_log-status_code  = ls_post_status-code.
*            wa_log-message_text = |PGI failed – HTTP { ls_post_status-code }: { lv_msg }|.
*          ENDIF.
**        APPEND wa_log TO et_log.
*
*        CATCH cx_root INTO DATA(lx_post).
*          wa_log-status_code  = 500.
*          wa_log-message_text = |PGI – POST exception: { lx_post->get_text( ) }|.
**        APPEND wa_log TO et_log.
*      ENDTRY.
*    ENDIF.
*  ENDMETHOD.





  METHOD createpgi.

    "------------------------------------------------------------
    " 1. Type declarations
    "------------------------------------------------------------
    TYPES: BEGIN OF ty_pgi_result,
             delivery TYPE c LENGTH 10,
             msg      TYPE c LENGTH 255,
           END OF ty_pgi_result.

    DATA lt_pgi_results TYPE HASHED TABLE OF ty_pgi_result
                        WITH UNIQUE KEY delivery.

    DATA lt_update TYPE TABLE FOR UPDATE zi_dispatch_sales.

    DATA: lv_url          TYPE string,
          lv_uri_get      TYPE string,
          lv_uri_post     TYPE string,
          lv_token        TYPE string,
          lv_etag         TYPE string,
          lv_response_txt TYPE string,
          lv_message      TYPE string,
          lv_error        TYPE string,
          lv_extracted    TYPE string,
          lv_delivery     TYPE c LENGTH 10,
          lv_stage        TYPE string,
          lv_auth         TYPE string,
          lv_plain        TYPE string,
          lv_encoded      TYPE string.

    "------------------------------------------------------------
    " 2. Read all headers
    "------------------------------------------------------------
    READ ENTITIES OF zi_dispatch_sales IN LOCAL MODE
      ENTITY zi_dispatch_sales
      ALL FIELDS
      WITH CORRESPONDING #( keys )
      RESULT DATA(lt_headers)
      FAILED DATA(lt_header_failed)
      REPORTED DATA(lt_header_reported).

    IF lt_headers IS INITIAL.
      RETURN.
    ENDIF.

    "------------------------------------------------------------
    " 3. Prepare API host URL
    "------------------------------------------------------------
    lv_url = cl_abap_context_info=>get_system_url( ).

    CONDENSE lv_url NO-GAPS.

    IF lv_url CP '*/'.

      lv_url = substring(
        val = lv_url
        off = 0
        len = strlen( lv_url ) - 1
      ).

    ENDIF.

    IF lv_url NS '-api.s4hana.cloud.sap'.

      REPLACE FIRST OCCURRENCE OF '.s4hana.cloud.sap'
        IN lv_url
        WITH '-api.s4hana.cloud.sap'.

    ENDIF.

    IF lv_url NS '://'.
      lv_url = |https://{ lv_url }|.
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

    IF lv_plain IS NOT INITIAL.

      lv_encoded =
        cl_web_http_utility=>encode_base64( lv_plain ).

      lv_auth = |Basic { lv_encoded }|.

    ENDIF.

    "------------------------------------------------------------
    " 5. Process every PGI request
    "------------------------------------------------------------
    LOOP AT lt_headers INTO DATA(ls_hdr).

      IF ls_hdr-action <> 'pgi'.
        CONTINUE.
      ENDIF.

      CLEAR:
        lv_uri_get,
        lv_uri_post,
        lv_token,
        lv_etag,
        lv_response_txt,
        lv_message,
        lv_error,
        lv_extracted,
        lv_delivery,
        lv_stage.

      lv_delivery = ls_hdr-delivery.

      "----------------------------------------------------------
      " 6. Validate delivery number
      "----------------------------------------------------------
      IF lv_delivery IS INITIAL.

        lv_message = 'PGI failed: Delivery number is blank'.

        APPEND VALUE #(
          %tky = ls_hdr-%tky
          msg  = lv_message
        ) TO lt_update.

        CONTINUE.

      ENDIF.

      "----------------------------------------------------------
      " 7. Prevent duplicate PGI for same delivery
      "----------------------------------------------------------
      READ TABLE lt_pgi_results
        INTO DATA(ls_previous_result)
        WITH TABLE KEY delivery = lv_delivery.

      IF sy-subrc = 0.

        APPEND VALUE #(
          %tky = ls_hdr-%tky
          msg  = ls_previous_result-msg
        ) TO lt_update.

        CONTINUE.

      ENDIF.

      "----------------------------------------------------------
      " 8. Validate API authentication
      "----------------------------------------------------------
      IF lv_auth IS INITIAL.

        lv_message =
          |PGI { lv_delivery }: API authentication not configured|.

      ELSE.

        "--------------------------------------------------------
        " 9. Execute PGI API
        "--------------------------------------------------------
        TRY.

            "----------------------------------------------------
            " Create HTTP destination
            "----------------------------------------------------
            lv_stage = 'CREATE_DESTINATION'.

            DATA(lo_dest) =
              cl_http_destination_provider=>create_by_url(
                i_url = lv_url
              ).

            "----------------------------------------------------
            " Create HTTP client
            "----------------------------------------------------
            lv_stage = 'CREATE_HTTP_CLIENT'.

            DATA(lo_http) =
              cl_web_http_client_manager=>create_by_http_destination(
                i_destination = lo_dest
              ).

            "----------------------------------------------------
            " 10. Build GET URL for delivery header
            "----------------------------------------------------
            lv_uri_get =
              |/sap/opu/odata/sap/API_OUTBOUND_DELIVERY_SRV;v=0002/| &&
              |A_OutbDeliveryHeader(DeliveryDocument='{ lv_delivery }')|.

            "----------------------------------------------------
            " 11. Fetch CSRF token and ETag
            "----------------------------------------------------
            lv_stage = 'FETCH_CSRF_TOKEN'.

            DATA(lo_get_req) = lo_http->get_http_request( ).

            lo_get_req->set_uri_path(
              i_uri_path = lv_uri_get
            ).

            lo_get_req->set_header_field(
              i_name  = 'x-csrf-token'
              i_value = 'fetch'
            ).

            lo_get_req->set_header_field(
              i_name  = 'Authorization'
              i_value = lv_auth
            ).

            lo_get_req->set_header_field(
              i_name  = 'Accept'
              i_value = 'application/json'
            ).

            DATA(lo_get_resp) =
              lo_http->execute(
                i_method = if_web_http_client=>get
              ).

            DATA(ls_get_status) = lo_get_resp->get_status( ).

            lv_response_txt = lo_get_resp->get_text( ).

            "----------------------------------------------------
            " 12. Handle GET failure
            "----------------------------------------------------
            IF ls_get_status-code <> 200.

              lv_error = ls_get_status-reason.

              CLEAR lv_extracted.

              FIND REGEX
                '"value"[[:space:]]*:[[:space:]]*"([^"]*)"'
                IN lv_response_txt
                SUBMATCHES lv_extracted.

              IF sy-subrc = 0 AND lv_extracted IS NOT INITIAL.
                lv_error = lv_extracted.
              ELSE.

                CLEAR lv_extracted.

                FIND REGEX
                  '"message"[[:space:]]*:[[:space:]]*"([^"]*)"'
                  IN lv_response_txt
                  SUBMATCHES lv_extracted.

                IF sy-subrc = 0 AND lv_extracted IS NOT INITIAL.
                  lv_error = lv_extracted.
                ENDIF.

              ENDIF.

              lv_message =
                |PGI GET failed { lv_delivery } HTTP { ls_get_status-code }: { lv_error }|.

            ELSE.

              "--------------------------------------------------
              " 13. Read CSRF token and ETag
              "--------------------------------------------------
              lv_token =
                lo_get_resp->get_header_field(
                  'x-csrf-token'
                ).

              lv_etag =
                lo_get_resp->get_header_field(
                  'ETag'
                ).

              "--------------------------------------------------
              " 14. Validate token and ETag
              "--------------------------------------------------
              IF lv_token IS INITIAL.

                lv_message =
                  |PGI { lv_delivery } failed: CSRF token missing|.

              ELSEIF lv_etag IS INITIAL.

                lv_message =
                  |PGI { lv_delivery } failed: ETag missing|.

              ELSE.

                "------------------------------------------------
                " 15. Build PGI URL
                "------------------------------------------------
                lv_uri_post =
                  |/sap/opu/odata/sap/API_OUTBOUND_DELIVERY_SRV;v=0002/| &&
                  |PostGoodsIssue?DeliveryDocument='{ lv_delivery }'|.

                "------------------------------------------------
                " 16. Prepare POST request
                "------------------------------------------------
                lv_stage = 'POST_GOODS_ISSUE'.

                DATA(lo_post_req) =
                  lo_http->get_http_request( ).

                lo_post_req->set_uri_path(
                  i_uri_path = lv_uri_post
                ).

                lo_post_req->set_header_field(
                  i_name  = 'x-csrf-token'
                  i_value = lv_token
                ).

                lo_post_req->set_header_field(
                  i_name  = 'Authorization'
                  i_value = lv_auth
                ).

                lo_post_req->set_header_field(
                  i_name  = 'if-match'
                  i_value = lv_etag
                ).

                lo_post_req->set_header_field(
                  i_name  = 'Content-Type'
                  i_value = 'application/json'
                ).

                lo_post_req->set_header_field(
                  i_name  = 'Accept'
                  i_value = 'application/json'
                ).

                "------------------------------------------------
                " 17. Execute PGI
                "------------------------------------------------
                DATA(lo_post_resp) =
                  lo_http->execute(
                    i_method = if_web_http_client=>post
                  ).

                DATA(ls_post_status) =
                  lo_post_resp->get_status( ).

                lv_response_txt =
                  lo_post_resp->get_text( ).

                "------------------------------------------------
                " 18. Handle PGI success
                "------------------------------------------------
                IF ls_post_status-code = 200
                   OR ls_post_status-code = 201
                   OR ls_post_status-code = 204.

                  lv_message =
                    |PGI posted successfully for delivery { lv_delivery }|.

                ELSE.

                  "----------------------------------------------
                  " 19. Handle PGI API failure
                  "----------------------------------------------
                  lv_error = ls_post_status-reason.

                  CLEAR lv_extracted.

                  FIND REGEX
                    '"value"[[:space:]]*:[[:space:]]*"([^"]*)"'
                    IN lv_response_txt
                    SUBMATCHES lv_extracted.

                  IF sy-subrc = 0 AND lv_extracted IS NOT INITIAL.

                    lv_error = lv_extracted.

                  ELSE.

                    CLEAR lv_extracted.

                    FIND REGEX
                      '"message"[[:space:]]*:[[:space:]]*"([^"]*)"'
                      IN lv_response_txt
                      SUBMATCHES lv_extracted.

                    IF sy-subrc = 0 AND lv_extracted IS NOT INITIAL.
                      lv_error = lv_extracted.
                    ENDIF.

                  ENDIF.

                  lv_message =
                    |PGI failed { lv_delivery } HTTP { ls_post_status-code }: { lv_error }|.

                ENDIF.

              ENDIF.

            ENDIF.

            "------------------------------------------------------
            " 20. Capture exact exception stage
            "------------------------------------------------------
          CATCH cx_root INTO DATA(lx_pgi).

            lv_message =
              |PGI { lv_delivery } failed at { lv_stage }: { lx_pgi->get_text( ) }|.

        ENDTRY.

      ENDIF.

      "----------------------------------------------------------
      " 21. Set fallback result
      "----------------------------------------------------------
      IF lv_message IS INITIAL.
        lv_message = |PGI { lv_delivery }: Unknown result|.
      ENDIF.

      "----------------------------------------------------------
      " 22. Cache result against delivery
      "----------------------------------------------------------
      INSERT VALUE #(
        delivery = lv_delivery
        msg      = lv_message
      ) INTO TABLE lt_pgi_results.

      "----------------------------------------------------------
      " 23. Map result to current RAP header
      "----------------------------------------------------------
      APPEND VALUE #(
        %tky = ls_hdr-%tky
        msg  = lv_message
      ) TO lt_update.

    ENDLOOP.

    "------------------------------------------------------------
    " 24. Update all RAP records together
    "------------------------------------------------------------
    IF lt_update IS NOT INITIAL.

      MODIFY ENTITIES OF zi_dispatch_sales IN LOCAL MODE
        ENTITY zi_dispatch_sales
        UPDATE FIELDS ( msg )
        WITH lt_update
        FAILED DATA(lt_upd_failed)
        REPORTED DATA(lt_upd_reported).

    ENDIF.

  ENDMETHOD.

ENDCLASS.
