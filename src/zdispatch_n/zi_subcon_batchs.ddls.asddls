@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'subcon grn batchs'
@Metadata.ignorePropagatedAnnotations: true
define view entity zi_subcon_batchs
  as select from    zisubcon_hdr             as a
    left outer join zisubcon_itm             as b on a.id = b.id
    left outer join I_MaterialDocumentItem_2 as c on b.batch = c.Batch
{
  key b.batch,
      b.pcsquantity,
      @Semantics.quantity.unitOfMeasure: 'MaterialBaseUnit'
      c.QuantityInBaseUnit as QUANTITY,
      b.material,
      c.MaterialBaseUnit,
      b.sizeset
}
where
      a.postingstatus = 'SUCCESS'
  and b.movementtype  = '101'
