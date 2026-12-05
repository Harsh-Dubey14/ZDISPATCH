
@EndUserText.label: 'Dispatch Delivered Quantity'
@AccessControl.authorizationCheck: #NOT_REQUIRED
@Metadata.ignorePropagatedAnnotations: true

define view entity ZI_DS_DELIVERED
  as select from I_DeliveryDocumentItem as d
{
  key d.ReferenceSDDocument     as SalesOrder,
  key d.ReferenceSDDocumentItem as SalesOrderItem,

      cast(
        sum(
          get_numeric_value( d.ActualDeliveryQuantity )
        )
        as abap.dec(18,3)
      ) as DeliveredQty
}
where d.ReferenceSDDocument <> ''
group by
  d.ReferenceSDDocument,
  d.ReferenceSDDocumentItem
