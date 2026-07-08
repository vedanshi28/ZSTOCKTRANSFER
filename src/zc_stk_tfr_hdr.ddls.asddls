@Metadata.allowExtensions: true
@Metadata.ignorePropagatedAnnotations: true
@EndUserText: {
  label: '###GENERATED Core Data Service Entity'
}
@ObjectModel: {
  sapObjectNodeType.name: 'ZSTK_TFR_HDR'
}
@AccessControl.authorizationCheck: #NOT_REQUIRED
define root view entity ZC_STK_TFR_HDR
  provider contract transactional_query
  as projection on ZR_STK_TFR_HDR
  association [1..1] to ZR_STK_TFR_HDR as _BaseEntity on  $projection.Materialdocument     = _BaseEntity.Materialdocument
                                                      and $projection.Materialdocumentyear = _BaseEntity.Materialdocumentyear
{
      @UI.selectionField: [{ position: 10 }]
  key Materialdocument,
      @UI.selectionField: [{ position: 20 }]
  key Materialdocumentyear,
      @UI.selectionField: [{ position: 30 }]
      Company,
      Headertext,
      Postingdate,
      Documentdate,
      @UI.selectionField: [{ position: 30 }]
      Department,
      @UI.selectionField: [{ position: 50 }]
      @Consumption.valueHelpDefinition: [{
        entity: { name: 'ZI_PURCHREQ', element: 'PurchaseRequisition' }
      }]
      PurchReq,
      IsAccepted,
      IsRejected,
      RejectionRemark,
      @Semantics: {
        user.createdBy: true
      }
      CreatedBy,
      @Semantics: {
        systemDateTime.createdAt: true
      }
      CreatedAt,
//      @Semantics: {
//      user.createdBy: true
//      }
      AcceptedBy,
//      @Semantics: {
//         systemDateTime.createdAt: true
//       }
      AcceptedAt,

//      @Semantics: {
//      user.createdBy: true
//      }
      RejectedBy,
//      @Semantics: {
//      systemDateTime.createdAt: true
//      }
      RejectedAt,
      LastChangedBy,
      @Semantics: {
        systemDateTime.localInstanceLastChangedAt: true
      }
      LastChangedAt,
      @Semantics: {
        systemDateTime.lastChangedAt: true
      }
      LocalLastChangedAt,
      _BaseEntity,
      _Lines : redirected to composition child ZC_STK_TFR_ITM
}
