@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Cds For Stock Transfer Report'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZCDS_StockTransferReport as select from I_MaterialDocumentHeader_2 as a
inner join I_MaterialDocumentItem_2 as b on a.MaterialDocument = b.MaterialDocument
{
key a.MaterialDocument,
a.DocumentDate,
a.MaterialDocumentHeaderText
    
}where b.GoodsMovementType = '313'
