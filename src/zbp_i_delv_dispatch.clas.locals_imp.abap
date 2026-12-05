CLASS lhc_zi_delv_dispatch DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.

    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR zi_delv_dispatch RESULT result.

    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR zi_delv_dispatch RESULT result.
    METHODS deliveryoncreate FOR DETERMINE ON MODIFY
      IMPORTING keys FOR zi_delv_dispatch~deliveryoncreate.

ENDCLASS.

CLASS lhc_zi_delv_dispatch IMPLEMENTATION.

  METHOD get_instance_authorizations.
  ENDMETHOD.

  METHOD get_global_authorizations.
  ENDMETHOD.

  METHOD deliveryoncreate.


    READ  ENTITIES OF zi_delv_dispatch IN LOCAL MODE
                ENTITY zi_delv_dispatch
                ALL FIELDS
                WITH CORRESPONDING #( keys )
                RESULT DATA(lt_headers).
    READ TABLE lt_headers INTO DATA(wa_headers) INDEX 1.
    IF wa_headers-action = 'Delivery'.
      DATA(lo_proc) = NEW cl_abap_parallel( p_percentage = 30 ).
      DATA lt_parallel TYPE cl_abap_parallel=>t_in_inst_tab.

      INSERT NEW zcl_delv_parallel(
        lt_mat_details = CORRESPONDING #( lt_headers )
      ) INTO TABLE lt_parallel.

*      lo_proc->run_inst(
*        EXPORTING p_in_tab  = lt_parallel
*        IMPORTING p_out_tab = DATA(lt_finished)
*      ).

      IF lt_parallel IS NOT INITIAL.
        lo_proc->run_inst( EXPORTING p_in_tab = lt_parallel
                                     p_debug  = abap_false
                           IMPORTING p_out_tab = DATA(lt_finished1) ).

        LOOP AT lt_finished1 INTO DATA(ls_finished).
          DATA(lo_instance)  = CAST zcl_delv_parallel( ls_finished-inst ).
          DATA(lt_generated) = lo_instance->it_mat_final. "it_po_final.

          READ TABLE lt_generated INTO DATA(w_g) INDEX 1.

        ENDLOOP.

        LOOP AT lt_headers ASSIGNING FIELD-SYMBOL(<fs_hdr>).
          <fs_hdr>-delv = w_g-delivery.
          <fs_hdr>-mess = w_g-msg.
        ENDLOOP.

        MODIFY ENTITIES OF zi_delv_dispatch IN LOCAL MODE
     ENTITY zi_delv_dispatch
     UPDATE FIELDS ( delv mess )
     WITH VALUE #( ( %tky      = wa_headers-%tky
                     delv   = w_g-delivery
                     mess   = w_g-msg ) )
     FAILED   DATA(lt_pgi_failed)
     REPORTED DATA(lt_pgi_reported).
      ENDIF.

    ELSEIF wa_headers-action = 'PGI'.

      DATA: lv_plain        TYPE string,
            lv_encoded      TYPE string,
            lv_auth         TYPE string,
            lv_token        TYPE string,
            lv_etag         TYPE string,
            lv_uri_get      TYPE string,
            lv_uri_post     TYPE string,
            lv_response_txt TYPE string,
            lv_msg          TYPE string,
            lv_delivery     TYPE vbeln.

      " ── Read header data for each selected key ──────────────────────────────
*    READ ENTITIES OF zi_delv_dispatch IN LOCAL MODE
*      ENTITY zi_delv_dispatch
*      FIELDS ( delv )
*      WITH CORRESPONDING #( keys )
*      RESULT DATA(lt_hdr)
*      FAILED failed
*      REPORTED reported.

      IF lt_headers[] IS NOT INITIAL.
        SORT lt_headers BY delv .
        DELETE ADJACENT DUPLICATES FROM lt_headers COMPARING delv .
      ENDIF.

      lv_plain   = |BAS_USER:FyfGjZXxZwtPu(uVR5XBqobbgDLVsahveXMQlmAe|.
      lv_encoded = cl_web_http_utility=>encode_base64( lv_plain ).
      lv_auth    = |Basic { lv_encoded }|.

      LOOP AT lt_headers INTO DATA(wa_hdr).

        CLEAR: lv_token, lv_etag, lv_uri_get, lv_uri_post,
               lv_response_txt, lv_msg, lv_delivery.

        " ── Derive %tky from keys table using HeaderId ────────────────────────
        READ TABLE keys INTO DATA(wa_key)
          WITH KEY salesorder = wa_hdr-salesorder salesorderitem = wa_hdr-salesorderitem
                   material = wa_hdr-material  sstring = wa_hdr-sstring.
        IF sy-subrc <> 0.
          CONTINUE.
        ENDIF.

        " ── Skip if delivery is blank ──────────────────────────────────────────
        IF wa_hdr-delv IS INITIAL.
          APPEND VALUE #( %tky        = wa_key-%tky
                          %msg        = new_message_with_text(
                                          severity = if_abap_behv_message=>severity-error
                                          text     = |No delivery found, PGI skipped| )
                          %element-delv = if_abap_behv=>mk-on )
                 TO reported-zi_delv_dispatch.
          CONTINUE.
        ENDIF.

        lv_delivery = wa_hdr-delv.

        TRY.
            DATA(lo_dest) = cl_http_destination_provider=>create_by_url(
              i_url = 'https://my433482-api.s4hana.cloud.sap' ).

            DATA(lo_http) = cl_web_http_client_manager=>create_by_http_destination(
              i_destination = lo_dest ).

          CATCH cx_root INTO DATA(lx_dest).
            APPEND VALUE #( %tky = wa_key-%tky
                            %msg = new_message_with_text(
                                     severity = if_abap_behv_message=>severity-error
                                     text     = | Destination error – { lx_dest->get_text( ) }| ) )
                   TO reported-zi_delv_dispatch.
            CONTINUE.
        ENDTRY.

        lv_uri_get = |/sap/opu/odata/sap/API_OUTBOUND_DELIVERY_SRV;v=0002/| &&
                     |A_OutbDeliveryHeader('{ lv_delivery }')|.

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
              APPEND VALUE #( %tky = wa_key-%tky
                              %msg = new_message_with_text(
                                       severity = if_abap_behv_message=>severity-error
                                       text     = |Pack { wa_hdr-Delv }: CSRF fetch failed – | &&
                                                  |HTTP { ls_get_status-code } { ls_get_status-reason }| ) )
                     TO reported-zi_delv_dispatch.
              CONTINUE.
            ENDIF.

          CATCH cx_root INTO DATA(lx_get).
            APPEND VALUE #( %tky = wa_key-%tky
                            %msg = new_message_with_text(
                                     severity = if_abap_behv_message=>severity-error
                                     text     = |Pack { wa_hdr-Delv }: GET exception – { lx_get->get_text( ) }| ) )
                   TO reported-zi_delv_dispatch.
            CONTINUE.
        ENDTRY.

        " ── POST to PostGoodsIssue ───────────────────────────────────────────────
        lv_uri_post = |/sap/opu/odata/sap/API_OUTBOUND_DELIVERY_SRV;v=0002/| &&
                      |PostGoodsIssue?DeliveryDocument='{ lv_delivery }'|.

        TRY.
            DATA(lo_post_req) = lo_http->get_http_request( ).
            lo_post_req->set_uri_path( i_uri_path = lv_uri_post ).
            lo_post_req->set_header_field( i_name = 'x-csrf-token'  i_value = lv_token ).
            lo_post_req->set_header_field( i_name = 'Authorization' i_value = lv_auth ).
            lo_post_req->set_header_field( i_name = 'Content-Type'  i_value = 'application/json' ).
            lo_post_req->set_header_field( i_name = 'Accept'        i_value = 'application/json' ).
            lo_post_req->set_header_field( i_name = 'if-match'      i_value = lv_etag ).

            DATA(lo_post_resp)   = lo_http->execute( i_method = if_web_http_client=>post ).
            lv_response_txt      = lo_post_resp->get_text( ).
            DATA(ls_post_status) = lo_post_resp->get_status( ).

            IF ls_post_status-code = 200 OR ls_post_status-code = 201.
              APPEND VALUE #( %tky = wa_key-%tky
                              %msg = new_message_with_text(
                                       severity = if_abap_behv_message=>severity-success
                                       text     = |PGI posted successfully | &&
                                                  |for delivery { lv_delivery }| ) )
                     TO reported-zi_delv_dispatch.

            ELSE.
              lv_msg = lv_response_txt.
              DATA(lv_val_start) = find( val = lv_msg sub = '"value":"' ).
              IF lv_val_start > 0.
                DATA(lv_after) = substring_after( val = lv_msg sub = '"value":"' ).
                DATA(lv_end)   = find( val = lv_after sub = '"' ).
                IF lv_end > 0.
                  lv_msg = substring( val = lv_after len = lv_end ).
                ENDIF.
              ENDIF.

              APPEND VALUE #( %tky = wa_key-%tky
                              %msg = new_message_with_text(
                                       severity = if_abap_behv_message=>severity-error
                                       text     = |PGI failed – | &&
                                                  |HTTP { ls_post_status-code }: { lv_msg }| ) )
                     TO reported-zi_delv_dispatch.
            ENDIF.

          CATCH cx_root INTO DATA(lx_post).
            APPEND VALUE #( %tky = wa_key-%tky
                            %msg = new_message_with_text(
                                     severity = if_abap_behv_message=>severity-error
                                     text     = |Pack { wa_hdr-Delv }: POST exception – { lx_post->get_text( ) }| ) )
                   TO reported-zi_delv_dispatch.
        ENDTRY.

        MODIFY ENTITIES OF zi_delv_dispatch IN LOCAL MODE
      ENTITY zi_delv_dispatch
      UPDATE FIELDS ( pack_no pack_mess )
      WITH VALUE #( ( %tky      = wa_key-%tky
                      pack_no   = wa_hdr-Delv
                      pack_mess = lv_response_txt ) )
      FAILED   DATA(lt_pgi_failed1)
      REPORTED DATA(lt_pgi_reported1).

      ENDLOOP.

    ENDIF.

  ENDMETHOD.

ENDCLASS.
