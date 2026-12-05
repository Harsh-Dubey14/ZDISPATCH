
@EndUserText.label: 'Existing Dispatch Deliveries'
@AccessControl.authorizationCheck: #NOT_REQUIRED
@Metadata.ignorePropagatedAnnotations: true

define view entity ZI_DS_EXISTING
  as select from zdispatch_sales as h

    inner join I_DeliveryDocument as d
      on d.DeliveryDocument = h.delivery

    left outer join I_DeliveryDocumentItem as di
      on  di.DeliveryDocument     = h.delivery
      and di.DeliveryDocumentItem = h.delv_item

    left outer join ZI_DS_SAVEDQTY as i
      on  i.DispatchID     = h.id
      and i.SalesOrder     = h.sales_order
      and i.SalesOrderItem = h.sales_order_item

{
  key h.sales_order      as SalesOrder,
  key h.sales_order_item as SalesOrderItem,
  key h.delivery         as Delivery,
  key h.delv_item        as DeliveryItem,

      h.id as DispatchID,

      cast(
        coalesce(
          i.ZQty,
          0
        )
        as abap.dec(13,3)
      ) as ZQty,

      di.PickingStatus       as PStatus,
      di.GoodsMovementStatus as Goods
}
where h.action = 'delivery'
  and h.delivery <> ''
