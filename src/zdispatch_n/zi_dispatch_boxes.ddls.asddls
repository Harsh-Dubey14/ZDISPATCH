@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'For Dispatch Box Details'
@Metadata.ignorePropagatedAnnotations: true

define view entity ZI_DISPATCH_BOXES
  as select from zi_921_batchs as b

{
  key b.IssgOrRcvgBatch  as batch,
      @Semantics.quantity.unitOfMeasure: 'MaterialBaseUnit'
      b.Quantity         as quantity,
      b.MaterialBaseUnit as MaterialBaseUnit,
      b.Material         as Style

}
where
  b.IssgOrRcvgBatch <> ''

union all select from zi_box_packing_batchs as c

{
  key c.IssgOrRcvgBatch  as batch,
      c.quantity         as quantity,
      c.MaterialBaseUnit as MaterialBaseUnit,
      c.Material         as Style

}
where
  c.IssgOrRcvgBatch <> ''
union all select from zi_subcon_batchs as D

{
  key D.batch            as batch,
      D.QUANTITY         as quantity,
      D.MaterialBaseUnit as MaterialBaseUnit,
      D.material         as Style
}
