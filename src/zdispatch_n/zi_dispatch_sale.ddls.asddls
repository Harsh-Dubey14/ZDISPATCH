@EndUserText.label: 'Dispatch Sales'
@AccessControl.authorizationCheck: #NOT_REQUIRED
@Metadata.ignorePropagatedAnnotations: true
@Metadata.allowExtensions: true

define view entity ZI_DISPATCH_SALE
  as select from zi_sdispatch_sales_base as a
{
  key a.SalesOrder,
  key a.SalesOrderItem,
  key a.delivery,

      a.DeliveryItem,
      a.PostingDate,
      a.Product,
      a.Color,
      a.ZSize,
      a.Plant,
      a.OrderQty,

      cast( '5' as abap.dec( 15, 3 ) ) as PcQty,

      a.AvailableQty,
      a.AvailableQtybg,
      a.PendingQty,
      a.DISQty,
      a.Customer,
      a.CustomerName,
      a.SalesOrg,
      a.zwbqty,
      a.zwobqty,
      a.zunit,
      a.zqty,
      a.pstatus,
      a.goods,
      BagToPcRate
}

/*
 * ============================================================
 * Extra blank row when:
 *
 * 1. Delivery already exists
 * 2. Pending quantity is still available
 *
 * Example:
 * Order = 4
 * Delivery = 2
 *
 * Existing row:
 * 1234 | 800001 | Pending 2
 *
 * Additional row:
 * 1234 | blank  | Pending 2
 * ============================================================
 */

union

select from zi_sdispatch_sales_base as p
{
  key p.SalesOrder,
  key p.SalesOrderItem,

  key cast(
        '' as abap.char( 10 )
      )                                  as delivery,

      cast(
        '000000' as abap.numc( 6 )
      )                                  as DeliveryItem,

      p.PostingDate,
      p.Product,
      p.Color,
      p.ZSize,
      p.Plant,
      p.OrderQty,

      cast(
        '5' as abap.dec( 15, 3 )
      )                                  as PcQty,

      p.AvailableQty,
      p.AvailableQtybg,
      p.PendingQty,
      p.DISQty,
      p.Customer,
      p.CustomerName,
      p.SalesOrg,
      p.zwbqty,
      p.zwobqty,
      p.zunit,

      cast(
        0 as abap.dec( 13, 3 )
      )                                  as zqty,

      cast(
        '' as abap.char( 1 )
      )                                  as pstatus,

      cast(
        '' as abap.char( 1 )
      )                                  as goods,
       BagToPcRate
}
where
      p.delivery   <> ''
  and p.PendingQty <> 0
