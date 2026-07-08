@AccessControl.authorizationCheck: #NOT_REQUIRED
@Metadata.allowExtensions: true
@ObjectModel.sapObjectNodeType.name: 'ZSTK_TFR_HDR'
@EndUserText.label: '###GENERATED Core Data Service Entity'
define root view entity ZR_STK_TFR_HDR
  as select from zstk_tfr_hdr 
composition [0..*] of ZR_STK_TFR_ITM as _Lines
{
  key materialdocument as Materialdocument,
  key materialdocumentyear as Materialdocumentyear,
  company as Company,
  headertext as Headertext,
  postingdate as Postingdate,
  documentdate as Documentdate,
  department as Department,
  purch_req as PurchReq,
  is_accepted as IsAccepted,
  is_rejected as IsRejected,
  rejection_remark as RejectionRemark,
  @Semantics.user.createdBy: true
  created_by as CreatedBy,
  @Semantics.systemDateTime.createdAt: true
  created_at as CreatedAt,
  @Semantics.user.createdBy: true
  accepted_by as AcceptedBy,
  @Semantics.systemDateTime.createdAt: true
  accepted_at as AcceptedAt,
  @Semantics.user.createdBy: true
  rejected_by as RejectedBy,
  @Semantics.systemDateTime.createdAt: true
  rejected_at as RejectedAt,
  @Semantics.user.localInstanceLastChangedBy: true
  last_changed_by as LastChangedBy,
  @Semantics.systemDateTime.localInstanceLastChangedAt: true
  last_changed_at as LastChangedAt,
  @Semantics.systemDateTime.lastChangedAt: true
  local_last_changed_at as LocalLastChangedAt,
  _Lines
}
