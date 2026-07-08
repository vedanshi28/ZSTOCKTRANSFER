@Metadata.allowExtensions: true
@Metadata.ignorePropagatedAnnotations: true
@EndUserText: {
  label: '###GENERATED Core Data Service Entity'
}
@ObjectModel: {
  sapObjectNodeType.name: 'ZSTK_TFR_ITM'
}
@AccessControl.authorizationCheck: #NOT_REQUIRED
define view entity ZC_STK_TFR_ITM
  as projection on ZR_STK_TFR_ITM
  association [1..1] to ZR_STK_TFR_ITM as _BaseEntity on $projection.Materialdocument = _BaseEntity.Materialdocument and $projection.Materialdocumentyear = _BaseEntity.Materialdocumentyear and $projection.Materialdocumentitem = _BaseEntity.Materialdocumentitem
{
  key Materialdocument,
  key Materialdocumentyear,
  key Materialdocumentitem,
  Product,
  FromLocation,
  ToLocation,
  FromPlant,
  ToPlant,
  FromBatch,
  ToBatch,
  @Semantics: {
    quantity.unitOfMeasure: 'Unit'
  }
  Quantity,
  @Consumption: {
    valueHelpDefinition: [ {
      entity.element: 'UnitOfMeasure', 
      entity.name: 'I_UnitOfMeasureStdVH', 
      useForValidation: true
    } ]
  }
  Unit,
  @Semantics: {
    quantity.unitOfMeasure: 'ConvertedUnit'
  }
  ConvertedQty,
  @Consumption: {
    valueHelpDefinition: [ {
      entity.element: 'UnitOfMeasure', 
      entity.name: 'I_UnitOfMeasureStdVH', 
      useForValidation: true
    } ]
  }
  ConvertedUnit,
  @Semantics: {
    user.createdBy: true
  }
  CreatedBy,
  @Semantics: {
    systemDateTime.createdAt: true
  }
  CreatedAt,
  @Semantics: {
    user.localInstanceLastChangedBy: true
  }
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
  _Header : redirected to parent ZC_STK_TFR_HDR
}
