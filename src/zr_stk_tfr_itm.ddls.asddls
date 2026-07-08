@AccessControl.authorizationCheck: #NOT_REQUIRED
@Metadata.allowExtensions: true
@ObjectModel.sapObjectNodeType.name: 'ZSTK_TFR_ITM'
@EndUserText.label: '###GENERATED Core Data Service Entity'
define view entity ZR_STK_TFR_ITM
  as select from zstk_tfr_itm 
association to parent ZR_STK_TFR_HDR as _Header on $projection.Materialdocument = _Header.Materialdocument 
                                               and $projection.Materialdocumentyear = _Header.Materialdocumentyear
{
  key materialdocument as Materialdocument,
  key materialdocumentyear as Materialdocumentyear,
  key materialdocumentitem as Materialdocumentitem,
  product as Product,
  from_location as FromLocation,
  to_location as ToLocation,
  from_plant as FromPlant,
  to_plant as ToPlant,
  from_batch as FromBatch,
  to_batch as ToBatch,
  @Semantics.quantity.unitOfMeasure: 'Unit'
  quantity as Quantity,
  @Consumption.valueHelpDefinition: [ {
    entity.name: 'I_UnitOfMeasureStdVH', 
    entity.element: 'UnitOfMeasure', 
    useForValidation: true
  } ]
  unit as Unit,
  @Semantics.quantity.unitOfMeasure: 'ConvertedUnit'
  converted_qty as ConvertedQty,
  @Consumption.valueHelpDefinition: [ {
    entity.name: 'I_UnitOfMeasureStdVH', 
    entity.element: 'UnitOfMeasure', 
    useForValidation: true
  } ]
  converted_unit as ConvertedUnit,
  @Semantics.user.createdBy: true
  created_by as CreatedBy,
  @Semantics.systemDateTime.createdAt: true
  created_at as CreatedAt,
  @Semantics.user.localInstanceLastChangedBy: true
  last_changed_by as LastChangedBy,
  @Semantics.systemDateTime.localInstanceLastChangedAt: true
  last_changed_at as LastChangedAt,
  @Semantics.systemDateTime.lastChangedAt: true
  local_last_changed_at as LocalLastChangedAt,
  _Header
}
