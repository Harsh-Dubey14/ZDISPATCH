@EndUserText.label: 'Dispatch Picking Quantities'
@AccessControl.authorizationCheck: #NOT_REQUIRED
@Metadata.ignorePropagatedAnnotations: true

define view entity ZI_DS_PICKQTY
  as select from I_DeliveryDocumentItem as d
{
  key d.Product as Product,
  key d.Plant   as Plant,

      cast(
        sum(
          case
            when d.GoodsMovementStatus <> 'C'
             and d.PickingStatus = 'C'
            then
              get_numeric_value(
                d.ActualDeliveryQuantity
              )
            else
              0
          end
        )
        as abap.dec(18,3)
      )         as ZWBQty,

      cast(
        sum(
          case
            when d.GoodsMovementStatus <> 'C'
             and d.PickingStatus <> 'C'
            then
              get_numeric_value(
                d.ActualDeliveryQuantity
              )
            else
              0
          end
        )
        as abap.dec(18,3)
      )         as ZWOBQty
}
group by
  d.Product,
  d.Plant
