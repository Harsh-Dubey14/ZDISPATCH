@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'for box packing batchs'
@Metadata.ignorePropagatedAnnotations: true
define view entity zi_box_packing_batchs
  as select from    I_MaterialDocumentHeader_2 as a
    left outer join I_MaterialDocumentItem_2   as b on  a.MaterialDocument     = b.MaterialDocument
                                                    and a.MaterialDocumentYear = b.MaterialDocumentYear

{
  key b.IssgOrRcvgBatch,
      b.Material,
      @Semantics.quantity.unitOfMeasure: 'MaterialBaseUnit'
      sum(b.QuantityInBaseUnit) as quantity,
      b.MaterialBaseUnit

}
where
      a.MaterialDocumentHeaderText =  'Box Packing'
  and b.IsAutomaticallyCreated     <> 'X'
group by
  b.IssgOrRcvgBatch,
  b.Material,
  b.MaterialBaseUnit
