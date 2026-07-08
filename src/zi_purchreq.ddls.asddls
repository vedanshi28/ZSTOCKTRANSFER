@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Value Help for Purchase Requisition'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZI_PURCHREQ as select from I_PurchaseRequisitionItemAPI01 as a
inner join I_ProductDescription as b on a.Material = b.Product and b.Language = $session.system_language
left outer join I_ProductUnitsOfMeasure as c on a.Material = c.Product and a.BaseUnit != c.AlternativeUnit
{
    key a.PurchaseRequisition,
    a.PurchaseReqnCreationDate,
    a.Material,
    b.ProductDescription,
    '313' as GoodsMovementType,
    a.Plant as FromPlant,
    a.Plant as ToPlant,
    a.StorageLocation as FromLocation,
    a.Batch as FromBatch,
    @Semantics.quantity.unitOfMeasure: 'Unit'
    a.RequestedQuantity as Quantity,
    a.BaseUnit as Unit,
    c.AlternativeUnit,
    c.QuantityNumerator,
    c.QuantityDenominator
    
     
}
