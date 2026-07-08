CLASS zcl_http_post_pr_transfer DEFINITION
  PUBLIC
  CREATE PUBLIC .

  PUBLIC SECTION.

    TYPES: BEGIN OF ty_res_head,
             MaterialDocument     TYPE mblnr,
             MaterialDocumentYear TYPE gjahr,
             ErrorMessage         TYPE string,
             IsSuccess            TYPE string,
           END OF ty_res_head.



    INTERFACES if_http_service_extension .
    METHODS: postMIGO
      IMPORTING
                VALUE(request)     TYPE REF TO if_web_http_request
      RETURNING VALUE(lv_res_body) TYPE ty_res_head.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.



CLASS zcl_http_post_pr_transfer IMPLEMENTATION.



  METHOD if_http_service_extension~handle_request.
    CASE request->get_method( ).
      WHEN CONV string( if_web_http_client=>post ).
        DATA(lv_res_body) =  postMIGO( request = request  ).
        DATA(res_text) = xco_cp_json=>data->from_abap( lv_res_body )->to_string(  ).

        "================ MANUAL KEY FORMATTING =================
        REPLACE ALL OCCURRENCES OF '"MATERIALDOCUMENTYEAR"'      IN res_text WITH '"MaterialDocumentYear"'.
        REPLACE ALL OCCURRENCES OF '"MATERIALDOCUMENT"'      IN res_text WITH '"MaterialDocument"'.
        REPLACE ALL OCCURRENCES OF '"ERRORMESSAGE"'  IN res_text WITH '"ErrorMessage"'.
        REPLACE ALL OCCURRENCES OF '"ISSUCCESS"'    IN res_text WITH '"IsSuccess"'.

        response->set_status( i_code = 200 i_reason = 'OK' ).
        response->set_text( res_text ).
        response->set_header_field( i_name = 'Content-Type' i_value = 'application/json' ).
      WHEN OTHERS.
        response->set_status( i_code = 405 i_reason = 'Method Not Allowed' ).
        response->set_text( 'Only POST method is supported' ).
    ENDCASE.
  ENDMETHOD.


  METHOD postMIGO.
    DATA: lv_req_body TYPE ty_req_body.
    DATA(lv_body) = request->get_text( ).

    /ui2/cl_json=>deserialize(
         EXPORTING
           json = lv_body
         CHANGING
           data = lv_req_body
    ).

    TRY.

        DATA(migocid) = zcl_uniqidgen=>getCID( ).
        DATA: material TYPE c LENGTH 18,
              lv_error TYPE string.
        LOOP AT lv_req_body-proddivideditem INTO DATA(issue_line1).
          CLEAR material.
          material = |{ issue_line1-material ALPHA = IN }|.
          issue_line1-material = material.

          IF issue_line1-unit = 'NOs'.
            issue_line1-unit = 'NOS'.
          ENDIF.

          MODIFY lv_req_body-proddivideditem FROM issue_line1.
        ENDLOOP.

        ASSIGN lv_req_body-proddivideditem[ 1 ]-purchaserequisition TO FIELD-SYMBOL(<fs_pr>).

        MODIFY ENTITIES OF i_materialdocumenttp
        ENTITY materialdocument
        CREATE FROM VALUE #( (
            %cid                          =  migocid
            postingdate                   =  lv_req_body-postingdate
            documentdate                  =  lv_req_body-documentdate
            goodsmovementcode             =  '04'
            MaterialDocumentHeaderText    =  lv_req_body-headertext
            ReferenceDocument             =  lv_req_body-referencedocument
            %control = VALUE #(
                postingdate           = cl_abap_behv=>flag_changed
                documentdate          = cl_abap_behv=>flag_changed
                goodsmovementcode     = cl_abap_behv=>flag_changed
                MaterialDocumentHeaderText = cl_abap_behv=>flag_changed
                ReferenceDocument     = cl_abap_behv=>flag_changed
              )
            ) )
            CREATE BY \_materialdocumentitem
            FROM VALUE #( (
                    %cid_ref = migocid
                    %target = VALUE #( FOR issue_line IN lv_req_body-proddivideditem INDEX INTO i (
                          %cid =  |{ migocid }{ i WIDTH = 3 ALIGN = RIGHT PAD = '0' }|
                           plant                              =  issue_line-fromplant
                           material                           =  issue_line-material
                           goodsmovementtype                  =  issue_line-movementtype
                           storagelocation                    =  issue_line-fromlocation
                           batch                              =  issue_line-frombatch
                           quantityinentryunit                =  issue_line-quantity
                           entryunit                          =  issue_line-unit
                           IssuingOrReceivingPlant            =  issue_line-toplant
                           IssuingOrReceivingStorageLoc  =  issue_line-tolocation
                           IssgOrRcvgBatch                    =  issue_line-tobatch
                           MaterialDocumentItemText           = |{ <fs_pr> } - { issue_line-convertedquantity } { issue_line-alternativeunit }|
                           %control = VALUE #(
                               plant = cl_abap_behv=>flag_changed
                               material = cl_abap_behv=>flag_changed
                               goodsmovementtype = cl_abap_behv=>flag_changed
                               storagelocation = cl_abap_behv=>flag_changed
                               goodsmovementrefdoctype = cl_abap_behv=>flag_changed
                               batch = cl_abap_behv=>flag_changed
                               quantityinentryunit = cl_abap_behv=>flag_changed
                               entryunit = cl_abap_behv=>flag_changed
                               IssuingOrReceivingPlant = cl_abap_behv=>flag_changed
                               IssuingOrReceivingStorageLoc = cl_abap_behv=>flag_changed
                               IssgOrRcvgBatch = cl_abap_behv=>flag_changed
                               MaterialDocumentItemText = cl_abap_behv=>flag_changed
                          )
                      ) )
                   ) )
        MAPPED   DATA(ls_create_mappedi2)
        FAILED   DATA(ls_create_failedi2)
        REPORTED DATA(ls_create_reportedi2).

        IF ls_create_failedi2 IS INITIAL.

          COMMIT ENTITIES BEGIN
          RESPONSE OF i_materialdocumenttp
          FAILED DATA(commit_failedi2)
          REPORTED DATA(commit_reportedi2).

          IF ls_create_failedi2 IS INITIAL AND commit_failedi2 IS INITIAL AND lines( ls_create_mappedi2-materialdocument ) > 0.
            LOOP AT ls_create_mappedi2-materialdocument ASSIGNING FIELD-SYMBOL(<fs_migo>).
              CONVERT KEY OF i_materialdocumenttp FROM <fs_migo>-%pid TO <fs_migo>-%key.
              DATA(migo_no) = <fs_migo>-%key-materialdocument.
              DATA(migo_year) = <fs_migo>-%key-materialdocumentyear.
              lv_res_body-IsSuccess = 'true'.
            ENDLOOP.

          ELSE.
            ROLLBACK ENTITIES.
          ENDIF.

          COMMIT ENTITIES END.
        ENDIF.

        IF migo_no IS INITIAL.

          " Handle errors
          CLEAR lv_error.

          IF lines( commit_reportedi2-materialdocument ) > 0.
            lv_error = |{ sy-msgid } { sy-msgno }|.
          ENDIF.

          LOOP AT ls_create_reportedi2-materialdocumentitem ASSIGNING FIELD-SYMBOL(<fs_error5>).
            lv_error = | { <fs_error5>-%msg->if_message~get_text( ) } |.
          ENDLOOP.

          LOOP AT ls_create_reportedi2-materialdocumentitem ASSIGNING FIELD-SYMBOL(<fs_error6>).
            lv_error = | { <fs_error6>-%msg->if_message~get_text( ) } |.
          ENDLOOP.

          LOOP AT commit_reportedi2-materialdocument ASSIGNING FIELD-SYMBOL(<fs_error7>).
            lv_error = | { <fs_error7>-%msg->if_message~get_text( ) } |.
          ENDLOOP.

          LOOP AT commit_reportedi2-materialdocumentitem ASSIGNING FIELD-SYMBOL(<fs_error8>).
            lv_error = | { <fs_error8>-%msg->if_message~get_text( ) } |.
          ENDLOOP.
          lv_res_body-IsSuccess = 'false'.
        ELSE.

          SELECT SINGLE FROM zr_plant
          FIELDS Company
          WHERE Plant = @( lv_req_body-proddivideditem[ 1 ]-fromplant )
          INTO @DATA(Company).

          DATA(cid) = zcl_uniqidgen=>getCID( ).
          MODIFY ENTITIES OF zr_stk_tfr_hdr
          ENTITY ZrStkTfrHdr
          CREATE FIELDS ( Materialdocument Materialdocumentyear Company Department Headertext Postingdate Documentdate PurchReq )
          AUTO FILL CID
          WITH VALUE #( (
                             %cid = cid
                             Materialdocument = migo_no
                             Materialdocumentyear = migo_year
                             Company = Company
                             Department = lv_req_body-department
                             Headertext = lv_req_body-headertext
                             Postingdate = lv_req_body-postingdate
                             Documentdate = lv_req_body-documentdate
                             PurchReq = <fs_pr>
          ) )

                     ENTITY ZrStkTfrHdr
                     CREATE BY \_Lines
                     FIELDS ( Materialdocument Materialdocumentyear Materialdocumentitem Product FromBatch FromPlant FromLocation ToPlant ToLocation ToBatch Quantity Unit ConvertedQty ConvertedUnit )
                     WITH VALUE #( (
                             %cid_ref = cid
                             %target = VALUE #( FOR issue_line IN lv_req_body-proddivideditem INDEX INTO j (
                                 %cid =  |{ zcl_uniqidgen=>getCID( ) }{ j WIDTH = 3 ALIGN = RIGHT PAD = '0' }|
                                 Materialdocument = migo_no
                                 Materialdocumentyear = migo_year
                                 Materialdocumentitem = |{ j WIDTH = 3 ALIGN = RIGHT PAD = '0' }|
                                 Product = issue_line-material
                                 FromBatch = issue_line-frombatch
                                 FromPlant = issue_line-fromplant
                                 FromLocation = issue_line-fromlocation
                                 ToPlant = issue_line-toplant
                                 ToLocation = issue_line-tolocation
                                 ToBatch = issue_line-tobatch
                                 Quantity = issue_line-quantity
                                 Unit = issue_line-unit
                                 ConvertedQty = issue_line-convertedquantity
                                 ConvertedUnit = issue_line-alternativeunit
                             ) )
                         ) )
          MAPPED   DATA(ls_create_mapped)
          FAILED   DATA(ls_create_failed)
          REPORTED DATA(ls_create_reported).

          COMMIT ENTITIES BEGIN
       RESPONSE OF zr_stk_tfr_hdr
       FAILED DATA(commit_failed)
       REPORTED DATA(commit_reported).


          COMMIT ENTITIES END.

          SELECT SINGLE FROM zr_stk_tfr_hdr
          FIELDS Materialdocument, MaterialdocumentYear
          WHERE Materialdocument = @migo_no AND Materialdocumentyear = @migo_year
          INTO @DATA(ls_migo).

          IF ls_migo IS INITIAL.
            ROLLBACK ENTITIES.
            LOOP AT ls_create_reported-zrstktfrhdr ASSIGNING FIELD-SYMBOL(<fs_error10>).
              lv_error = | { <fs_error10>-%msg->if_message~get_text( ) } |.
            ENDLOOP.
            LOOP AT ls_create_reported-zrstktfritm ASSIGNING FIELD-SYMBOL(<fs_error13>).
              lv_error = | { <fs_error13>-%msg->if_message~get_text( ) } |.
            ENDLOOP.
            LOOP AT commit_reported-zrstktfrhdr ASSIGNING FIELD-SYMBOL(<fs_error11>).
              lv_error = | { <fs_error11>-%msg->if_message~get_text( ) } |.
            ENDLOOP.
            LOOP AT commit_reported-zrstktfritm ASSIGNING FIELD-SYMBOL(<fs_error12>).
              lv_error = | { <fs_error12>-%msg->if_message~get_text( ) } |.
            ENDLOOP.
          ENDIF.
        ENDIF.

        lv_res_body-MaterialDocument = migo_no.
        lv_res_body-MaterialDocumentYear = migo_year.
        lv_res_body-errormessage = lv_error.

      CATCH cx_root INTO DATA(lx_error).
        lv_res_body-IsSuccess = 'false'.
        lv_res_body-ErrorMessage = lx_error->get_text( ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
