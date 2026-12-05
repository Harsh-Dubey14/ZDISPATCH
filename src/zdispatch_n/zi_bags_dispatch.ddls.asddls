@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'for dispatch bags'
@Metadata.ignorePropagatedAnnotations: true
define view entity zi_bags_dispatch
  as select from    ZI_DISPATCH_BOXES as A
    left outer join ztbox_pack_i311   as B on A.batch = B.recdbatch
    left outer join ztb_subcon_921    as c on A.batch = c.targetbatch
    left outer join zi_subcon_batchs  as D on A.batch = D.batch
{
  key    A.batch,
  key    case
   when B.zsize is not initial
     then B.zsize
   when c.sizeset is not initial
     then c.sizeset
   else D.sizeset
   end   as zsize,
  key    case when
     B.color is not initial
     then B.color
     else 'MIX'
     end as color,
         @Semantics.quantity.unitOfMeasure: 'MaterialBaseUnit'
         A.quantity,
         A.MaterialBaseUnit,
         A.Style
}
where
  A.batch is not initial
group by
  A.batch,
  B.color,
  A.quantity,
  A.MaterialBaseUnit,
  B.zsize,
  c.sizeset,
  D.sizeset,
  A.Style
