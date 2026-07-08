class ZCL_HTTP_ACCEPTCLASS definition
  public
  create public .

public section.

  TYPES: BEGIN OF ty_doc,
           Materialdocument     TYPE mblnr,
           Materialdocumentyear TYPE gjahr,
           PurchReq             TYPE string,
         END OF ty_doc.

  TYPES: BEGIN OF ty_req_body,
           Process   TYPE string,
           Documents TYPE STANDARD TABLE OF ty_doc WITH DEFAULT KEY,
         END OF ty_req_body.

  TYPES: BEGIN OF ty_res,
           MaterialDocument     TYPE mblnr,
           MaterialDocumentYear TYPE gjahr,
           IsSuccess            TYPE string,
           ErrorMessage         TYPE string,
         END OF ty_res.

  INTERFACES if_http_service_extension .

  METHODS process_accept
    IMPORTING VALUE(request)   TYPE REF TO if_web_http_request
    RETURNING VALUE(rv_result) TYPE ty_res.

protected section.
private section.
ENDCLASS.



CLASS ZCL_HTTP_ACCEPTCLASS IMPLEMENTATION.


  METHOD if_http_service_extension~handle_request.
    CASE request->get_method( ).
      WHEN CONV string( if_web_http_client=>post ).
        DATA(ls_res) = process_accept( request = request ).
        DATA(res_text) = xco_cp_json=>data->from_abap( ls_res )->to_string( ).

        REPLACE ALL OCCURRENCES OF '"MATERIALDOCUMENTYEAR"' IN res_text WITH '"MaterialDocumentYear"'.
        REPLACE ALL OCCURRENCES OF '"MATERIALDOCUMENT"'     IN res_text WITH '"MaterialDocument"'.
        REPLACE ALL OCCURRENCES OF '"ERRORMESSAGE"'         IN res_text WITH '"ErrorMessage"'.
        REPLACE ALL OCCURRENCES OF '"ISSUCCESS"'            IN res_text WITH '"IsSuccess"'.

        response->set_status( i_code = 200 i_reason = 'OK' ).
        response->set_text( res_text ).
        response->set_header_field( i_name = 'Content-Type' i_value = 'application/json' ).
      WHEN OTHERS.
        response->set_status( i_code = 405 i_reason = 'Method Not Allowed' ).
        response->set_text( 'Only POST method is supported' ).
    ENDCASE.
  ENDMETHOD.


  METHOD process_accept.
    DATA: lv_req   TYPE ty_req_body,
          lv_error TYPE string.

    DATA(lv_body) = request->get_text( ).
    /ui2/cl_json=>deserialize(
      EXPORTING json = lv_body
      CHANGING  data = lv_req ).

    TRY.
        IF lv_req-documents IS INITIAL.
          rv_result-issuccess    = 'false'.
          rv_result-errormessage = 'No document supplied'.
          RETURN.
        ENDIF.

        DATA(ls_doc) = lv_req-documents[ 1 ].

        SELECT Materialdocument, Materialdocumentyear, Materialdocumentitem,
               Product, FromPlant, FromLocation, FromBatch,
               ToPlant, ToLocation, ToBatch, Quantity, Unit
          FROM zr_stk_tfr_itm
          WHERE Materialdocument     = @ls_doc-materialdocument
            AND Materialdocumentyear = @ls_doc-materialdocumentyear
          INTO TABLE @DATA(lt_items).

        IF lt_items IS INITIAL.
          rv_result-issuccess    = 'false'.
          rv_result-errormessage = 'No items found for the document'.
          RETURN.
        ENDIF.

        DATA(accept_cid) = zcl_uniqidgen=>getCID( ).
        DATA: material TYPE c LENGTH 18.

        MODIFY ENTITIES OF i_materialdocumenttp
        ENTITY materialdocument
        CREATE FROM VALUE #( (
            %cid                       = accept_cid
            postingdate                = cl_abap_context_info=>get_system_date( )
            documentdate               = cl_abap_context_info=>get_system_date( )
            goodsmovementcode          = '04'
            ReferenceDocument          = ls_doc-materialdocument
            %control = VALUE #(
                postingdate         = cl_abap_behv=>flag_changed
                documentdate        = cl_abap_behv=>flag_changed
                goodsmovementcode   = cl_abap_behv=>flag_changed
                ReferenceDocument   = cl_abap_behv=>flag_changed
                 )
          ) )
        CREATE BY \_materialdocumentitem
        FROM VALUE #( (
            %cid_ref = accept_cid
            %target = VALUE #( FOR ls_itm IN lt_items INDEX INTO i (
                %cid = |{ accept_cid }{ i WIDTH = 3 ALIGN = RIGHT PAD = '0' }|
                plant                        = ls_itm-toplant
                material                     = ls_itm-product
                goodsmovementtype            = '315'
                storagelocation              = ls_itm-tolocation
                batch                        = ls_itm-tobatch
                quantityinentryunit          = ls_itm-quantity
                entryunit                    = ls_itm-unit
                %control = VALUE #(
                    plant               = cl_abap_behv=>flag_changed
                    material            = cl_abap_behv=>flag_changed
                    goodsmovementtype   = cl_abap_behv=>flag_changed
                    storagelocation     = cl_abap_behv=>flag_changed
                    batch               = cl_abap_behv=>flag_changed
                    quantityinentryunit = cl_abap_behv=>flag_changed
                    entryunit           = cl_abap_behv=>flag_changed )
              ) )
          ) )
        MAPPED   DATA(ls_mapped)
        FAILED   DATA(ls_failed)
        REPORTED DATA(ls_reported).

        DATA: migo_no   TYPE mblnr,
              migo_year TYPE gjahr.

        IF ls_failed IS INITIAL.
          COMMIT ENTITIES BEGIN
            RESPONSE OF i_materialdocumenttp
            FAILED   DATA(commit_failed)
            REPORTED DATA(commit_reported).

          IF commit_failed IS INITIAL AND lines( ls_mapped-materialdocument ) > 0.
            LOOP AT ls_mapped-materialdocument ASSIGNING FIELD-SYMBOL(<fs_mig>).
              CONVERT KEY OF i_materialdocumenttp FROM <fs_mig>-%pid TO <fs_mig>-%key.
              migo_no   = <fs_mig>-%key-materialdocument.
              migo_year = <fs_mig>-%key-materialdocumentyear.
            ENDLOOP.
          ELSE.
            ROLLBACK ENTITIES.
          ENDIF.
          COMMIT ENTITIES END.
        ENDIF.

        IF migo_no IS INITIAL.
          LOOP AT ls_reported-materialdocumentitem ASSIGNING FIELD-SYMBOL(<fs_e1>).
            lv_error = |{ lv_error } { <fs_e1>-%msg->if_message~get_text( ) }|.
          ENDLOOP.
          LOOP AT commit_reported-materialdocument ASSIGNING FIELD-SYMBOL(<fs_e2>).
            lv_error = |{ lv_error } { <fs_e2>-%msg->if_message~get_text( ) }|.
          ENDLOOP.
          LOOP AT commit_reported-materialdocumentitem ASSIGNING FIELD-SYMBOL(<fs_e3>).
            lv_error = |{ lv_error } { <fs_e3>-%msg->if_message~get_text( ) }|.
          ENDLOOP.

          rv_result-issuccess    = 'false'.
          rv_result-errormessage = COND #( WHEN lv_error IS INITIAL
                                            THEN 'Accept posting (315) failed'
                                            ELSE lv_error ).
          RETURN.
        ENDIF.

        GET TIME STAMP FIELD DATA(lv_ts).
        MODIFY ENTITIES OF zr_stk_tfr_hdr
        ENTITY ZrStkTfrHdr
        UPDATE FIELDS ( IsAccepted AcceptedBy AcceptedAt )
        WITH VALUE #( (
            Materialdocument     = ls_doc-materialdocument
            Materialdocumentyear = ls_doc-materialdocumentyear
            IsAccepted           = abap_true
            AcceptedBy           = cl_abap_context_info=>get_user_technical_name( )
            AcceptedAt           = lv_ts
          ) )

        FAILED   DATA(upd_failed)
        REPORTED DATA(upd_reported).

        IF upd_failed IS INITIAL.
          COMMIT ENTITIES BEGIN
            RESPONSE OF zr_stk_tfr_hdr
            FAILED   DATA(hdr_commit_failed)
            REPORTED DATA(hdr_commit_reported).
          COMMIT ENTITIES END.

          IF hdr_commit_failed IS NOT INITIAL.
            lv_error = 'Accepted posting done but header status update failed'.
          ENDIF.
        ELSE.
          LOOP AT upd_reported-zrstktfrhdr ASSIGNING FIELD-SYMBOL(<fs_e4>).
            lv_error = |{ lv_error } { <fs_e4>-%msg->if_message~get_text( ) }|.
          ENDLOOP.
        ENDIF.

        rv_result-materialdocument     = migo_no.
        rv_result-materialdocumentyear = migo_year.
        rv_result-issuccess            = 'true'.
        rv_result-errormessage         = lv_error.

      CATCH cx_root INTO DATA(lx).
        rv_result-issuccess    = 'false'.
        rv_result-errormessage = lx->get_text( ).
    ENDTRY.
  ENDMETHOD.

ENDCLASS.
