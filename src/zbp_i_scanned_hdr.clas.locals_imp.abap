*CLASS lhc_zi_scanned_hdr DEFINITION INHERITING FROM cl_abap_behavior_handler.
*  PRIVATE SECTION.
*
*    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
*      IMPORTING keys REQUEST requested_authorizations FOR zi_scanned_hdr RESULT result.
*
*    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
*      IMPORTING REQUEST requested_authorizations FOR zi_scanned_hdr RESULT result.
*
*    METHODS postdocument
*      FOR DETERMINE ON SAVE
*      IMPORTING keys
*                  FOR zi_scanned_hdr~postdocument.
*    METHODS validateqty FOR VALIDATE ON SAVE
*       keys FOR zi_scanned_hdr~validateqty.
*
**    METHODS postdocument1 FOR DETERMINE ON SAVE
**      keys FOR zi_scanned_hdr~postdocument1.
*
*ENDCLASS.
*
*CLASS lhc_zi_scanned_hdr IMPLEMENTATION.
*
*  METHOD get_instance_authorizations.
*  ENDMETHOD.
*
*  METHOD get_global_authorizations.
*  ENDMETHOD.
*
*
*  METHOD postdocument.
*
*    DATA lt_header_update TYPE TABLE FOR UPDATE zi_scanned_hdr.
*    DATA lv_qty     TYPE p LENGTH 15 DECIMALS 3.
*    "------------------------------------------------------------
*    "Read newly created header records
*    "------------------------------------------------------------
*    READ ENTITIES OF zi_scanned_hdr IN LOCAL MODE
*      ENTITY zi_scanned_hdr
*      ALL FIELDS
*      WITH CORRESPONDING #( keys )
*      RESULT DATA(lt_headers)
*      FAILED DATA(lt_header_failed)
*      REPORTED DATA(lt_header_reported).
*
*    "------------------------------------------------------------
*    "Read corresponding scanned items
*    "------------------------------------------------------------
*    READ ENTITIES OF zi_scanned_hdr IN LOCAL MODE
*      ENTITY zi_scanned_hdr BY \_items
*      ALL FIELDS
*      WITH CORRESPONDING #( keys )
*      RESULT DATA(lt_items)
*      FAILED DATA(lt_item_failed)
*      REPORTED DATA(lt_item_reported).
*
*    READ TABLE lt_headers INTO DATA(wa_hdr) INDEX 1.
*    SELECT SINGLE *
*        FROM zscanned_hdr
*        WHERE sales_order = @wa_hdr-salesorder
*          AND sales_order_item = @wa_hdr-salesorderitem
*          AND delivery  = @wa_hdr-delivery
*          INTO @DATA(lv_hdr1).
*
*    SELECT SINGLE *
*        FROM zdis_sale_itm
*        WHERE sales_order = @wa_hdr-salesorder
*          AND sales_order_item = @wa_hdr-salesorderitem
*          AND zqty <> '0.000'
*          INTO @DATA(lv_hdr2).
*
*    LOOP AT lt_items INTO DATA(wa_itms).
*      lv_qty = lv_qty + wa_itms-quantity.
*    ENDLOOP.
*
**    IF lv_qty > lv_hdr2-zqty.
**    LOOP AT keys ASSIGNING FIELD-SYMBOL(<fs_key>).
**      APPEND VALUE #(
**        %tky        = <fs_key>-%tky
**        %state_area = 'VALIDATEQTY'
**      ) TO failed-zi_scanned_hdr.
**      APPEND VALUE #(
**        %tky        = <fs_key>-%tky
**        %state_area = 'VALIDATEQTY'
**        %msg        = new_message_with_text(
**                        severity = if_abap_behv_message=>severity-error
**                        text     = |Scanned qty { lv_qty } exceeds delivery qty { lv_hdr2-zqty }| )
**        %element-quantity = if_abap_behv=>mk-on
**      ) TO reported-zi_scanned_hdr.
**    ENDLOOP.
**  ENDIF.
*
*
*    READ TABLE lt_headers INTO DATA(wa_headers) INDEX 1.
*    DATA(lo_proc) = NEW cl_abap_parallel( p_percentage = 30 ).
*    DATA lt_parallel TYPE cl_abap_parallel=>t_in_inst_tab.
*
*    INSERT NEW zcl_delv_parallel(
*      lt_mat_details = CORRESPONDING #( lt_headers )
*      lt_mat_details1 = CORRESPONDING #( lt_items )
*    ) INTO TABLE lt_parallel.
*
*    IF lt_parallel IS NOT INITIAL.
*      lo_proc->run_inst( EXPORTING p_in_tab = lt_parallel
*                                   p_debug  = abap_false
*                         IMPORTING p_out_tab = DATA(lt_finished1) ).
*
*      LOOP AT lt_finished1 INTO DATA(ls_finished).
*        DATA(lo_instance)  = CAST zcl_delv_parallel( ls_finished-inst ).
*        DATA(lt_generated) = lo_instance->it_mat_final. "it_po_final.
*
*        READ TABLE lt_generated INTO DATA(w_g) INDEX 1.
*
*      ENDLOOP.
*
*      LOOP AT lt_headers ASSIGNING FIELD-SYMBOL(<fs_hdr>).
*        <fs_hdr>-delivery = w_g-delivery.
*        <fs_hdr>-msg      = w_g-msg.
*      ENDLOOP.
*
*      MODIFY ENTITIES OF zi_scanned_hdr IN LOCAL MODE
*   ENTITY zi_scanned_hdr
*   UPDATE FIELDS ( delivery msg )
*   WITH VALUE #( ( %tky       = wa_headers-%tky
*                   delivery   = w_g-delivery
*                   msg        = w_g-msg ) )
*   FAILED   DATA(lt_pgi_failed)
*   REPORTED DATA(lt_pgi_reported).
*    ENDIF.
*
*  ENDMETHOD.
*
**  METHOD PostDocument1.
**  ENDMETHOD.
*
*  METHOD validateqty.
*
*    DATA lv_qty TYPE p LENGTH 15 DECIMALS 3.
*    READ ENTITIES OF zi_scanned_hdr IN LOCAL MODE
*      ENTITY zi_scanned_hdr ALL FIELDS
*      WITH CORRESPONDING #( keys )
*      RESULT DATA(lt_headers).
*
*    READ ENTITIES OF zi_scanned_hdr IN LOCAL MODE
*      ENTITY zi_scanned_hdr BY \_items ALL FIELDS
*      WITH CORRESPONDING #( keys )
*      RESULT DATA(lt_items).
*
*    READ TABLE lt_headers INTO DATA(wa_hdr) INDEX 1.
*    SELECT SINGLE *
*      FROM zdis_sale_itm
*      WHERE sales_order      = @wa_hdr-salesorder
*        AND sales_order_item = @wa_hdr-salesorderitem
*        AND zqty            <> '0.000'
*      INTO @DATA(lv_hdr2).
*
*    LOOP AT lt_items INTO DATA(wa_itms).
*      lv_qty = lv_qty + wa_itms-quantity.
*    ENDLOOP.
*
*    IF lv_qty > lv_hdr2-zqty.
*
*      LOOP AT keys ASSIGNING FIELD-SYMBOL(<fs_key>).
*        " ✅ Only %tky needed in failed
*        APPEND VALUE #(
*          %tky = <fs_key>-%tky
*        ) TO failed-zi_scanned_hdr.
*        " ✅ %state_area removed from reported too
*        APPEND VALUE #(
*      %tky = <fs_key>-%tky
*      %msg = new_message_with_text(
*               severity = if_abap_behv_message=>severity-error
*               text     = |Scanned qty { lv_qty } exceeds delivery qty { lv_hdr2-zqty }| )
*    ) TO reported-zi_scanned_hdr.
*
*      ENDLOOP.
*
*    ENDIF.
*
*  ENDMETHOD.
*
*ENDCLASS.



*Commented on 03.12.2026 c-dex


CLASS lhc_zi_scanned_hdr DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR zi_scanned_hdr RESULT result.

    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR zi_scanned_hdr RESULT result.

    METHODS postdocument FOR DETERMINE ON SAVE
      IMPORTING keys FOR zi_scanned_hdr~postdocument.
ENDCLASS.

CLASS lhc_zi_scanned_hdr IMPLEMENTATION.
  METHOD get_instance_authorizations.
  ENDMETHOD.

  METHOD get_global_authorizations.
  ENDMETHOD.

  METHOD postdocument.
    READ ENTITIES OF zi_scanned_hdr IN LOCAL MODE
      ENTITY zi_scanned_hdr ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_headers).

    READ ENTITIES OF zi_scanned_hdr IN LOCAL MODE
      ENTITY zi_scanned_hdr BY \_Items ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_items).

    DATA lt_updates TYPE TABLE FOR UPDATE zi_scanned_hdr.
    DATA ls_update LIKE LINE OF lt_updates.
    DATA lt_parallel TYPE cl_abap_parallel=>t_in_inst_tab.
    DATA(lo_parallel) = NEW cl_abap_parallel( p_percentage = 30 ).

    LOOP AT lt_headers INTO DATA(ls_header).
      CLEAR lt_parallel.
      INSERT NEW zcl_delv_parallel(
        lt_mat_details = VALUE #( ( CORRESPONDING #( ls_header ) ) )
        lt_mat_details1 = VALUE #( FOR ls_item IN lt_items WHERE ( ScanID1 = ls_header-ScanID1 )
                                   ( CORRESPONDING #( ls_item ) ) )
      ) INTO TABLE lt_parallel.





      lo_parallel->run_inst(
        EXPORTING p_in_tab = lt_parallel
        IMPORTING p_out_tab = DATA(lt_finished) ).

      DATA(ls_finished) = VALUE #( lt_finished[ 1 ] OPTIONAL ).
      ls_update = VALUE #(
        %tky = ls_header-%tky
        Status = 'UNKNOWN'
        Msg = 'SAP did not confirm the batch update. Check the delivery before submitting again.' ).

      IF ls_finished-inst IS BOUND.
        DATA(lo_worker) = CAST zcl_delv_parallel( ls_finished-inst ).
        READ TABLE lo_worker->it_mat_final INTO DATA(ls_result) INDEX 1.
        IF sy-subrc = 0 AND ls_result-status IS NOT INITIAL AND ls_result-msg IS NOT INITIAL.
          ls_update-Status = ls_result-status.
          ls_update-Msg = ls_result-msg.
        ENDIF.
      ENDIF.
      APPEND ls_update TO lt_updates.
    ENDLOOP.

    MODIFY ENTITIES OF zi_scanned_hdr IN LOCAL MODE
      ENTITY zi_scanned_hdr UPDATE FIELDS ( Status Msg ) WITH lt_updates.
  ENDMETHOD.
ENDCLASS.

