@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'for box packing batchs'
@Metadata.ignorePropagatedAnnotations: true
define view entity zi_box_packing_batchs
  as select from    ztbox_pack_hdr  as a
    left outer join ztbox_pack_i311 as b on a.box_pack_id = b.box_pack_id
{


  key b.recdbatch                  as IssgOrRcvgBatch,
      b.style_name                 as Material,
      sum(b.quantity)              as quantity,
      cast('PC' as abap.unit( 3 )) as MaterialBaseUnit

}

where
     a.overall_status = '311_SUCCESS_261_FAILED'
  or a.overall_status = 'COMPLETED'
  or a.overall_status = '311_SUCCESS_261_PENDING'
  or a.overall_status = 'test'
group by
  b.recdbatch,
  b.style_name
