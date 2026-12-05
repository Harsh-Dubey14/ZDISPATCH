//@AccessControl.authorizationCheck: #NOT_REQUIRED
//@EndUserText.label: 'Pending Qty per Sales Order'
//define view entity ZI_DS_QTY_SO
//  as select from    ZI_DS_QTY       as Qty
//    left outer join ZI_DS_DEL_TOTAL as Del on  Qty.SalesOrder     = Del.SalesOrder
//                                           and Qty.SalesOrderItem = Del.SalesOrderItem
//{
//  key Qty.SalesOrder,
//  key Qty.SalesUnit,
//  key Qty.BaseUnit,
//
//      max( Qty.Plant )                                             as Plant,
//      max( Qty.SalesUnitToBaseNmrtr )                              as SalesUnitToBaseNmrtr,
//      max( Qty.SalesUnitToBaseDnmntr )                             as SalesUnitToBaseDnmntr,
//
//      cast( sum( Qty.OrderQuantity ) as abap.dec(23,3) )           as OrderQuantity,
//      cast( sum( Qty.OrderQuantity - coalesce( Del.TotalDeliveredQuantity, 0 ) )
//            as abap.dec(23,3) )                                    as PendingQuantity,
//      cast( sum( cast( ( Qty.OrderQuantity - coalesce( Del.TotalDeliveredQuantity, 0 ) )
//                   * cast( division( Qty.SalesUnitToBaseNmrtr,
//                                     Qty.SalesUnitToBaseDnmntr, 3 ) as abap.dec(13,3) )
//                   as abap.dec(16,3) ) )
//        as abap.dec(23,3) )                                        as PendingQuantityInBaseUnit,
//      cast( sum( Qty.OrderQuantityInBaseUnit ) as abap.dec(23,3) ) as OrderQuantityInBaseUnit
//}
//where
//  Qty.OrderQuantity > coalesce( Del.TotalDeliveredQuantity, 0 ) -- drop fully-delivered items before summing
//group by
//  Qty.SalesOrder,
//  Qty.SalesUnit,
//  Qty.BaseUnit


//commented on 02.12.2026 c-dex


@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Pending Qty per Sales Order Item'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZI_DS_QTY_SO
  as select from    ZI_DS_QTY       as Qty
    inner join      I_SalesDocument as Header on Header.SalesDocument = Qty.SalesOrder
    left outer join ZI_DS_DEL_TOTAL as Del    on  Qty.SalesOrder     = Del.SalesOrder
                                              and Qty.SalesOrderItem = Del.SalesOrderItem
{
  key Qty.SalesOrder,
  key Qty.SalesOrderItem,
      Qty.SalesUnit,
      Qty.BaseUnit,
      Qty.Plant,
      Qty.SalesUnitToBaseNmrtr,
      Qty.SalesUnitToBaseDnmntr,
      Qty.OrderQuantity,
      Qty.OrderQuantityInBaseUnit,

      cast( Qty.OrderQuantityInBaseUnit - coalesce( Del.TotalDeliveredQtyInBaseUnit, 0 )
            as abap.dec(23,3) )                                                            as PendingQuantityInBaseUnit,
      cast( ( cast( Qty.OrderQuantityInBaseUnit - coalesce( Del.TotalDeliveredQtyInBaseUnit, 0 ) as abap.decfloat34 )
              * Qty.SalesUnitToBaseDnmntr ) / Qty.SalesUnitToBaseNmrtr as abap.dec(23,3) ) as PendingQuantity
}
where
      Qty.OrderQuantityInBaseUnit  >  coalesce( Del.TotalDeliveredQtyInBaseUnit, 0 )
  and Qty.SalesUnitToBaseNmrtr     >  0
  and Qty.SalesDocumentRjcnReason  =  ''
  and Header.OverallDeliveryStatus <> 'C'
