//@AccessControl.authorizationCheck: #NOT_REQUIRED
//@EndUserText.label: 'Sales Order Header'
//@Metadata.ignorePropagatedAnnotations: true
//
//define view entity ZI_SalesOrderHeader
//
//  as select from I_SalesDocument as Header
//    inner join   ZI_DS_QTY_SO    as Qty on Header.SalesDocument = Qty.SalesOrder
//{
//  key Header.SalesDocument             as SalesOrder,
//  key cast('' as abap.char(6))         as SalesOrderItem,
//  key cast('' as abap.char(10))        as Delivery,
//
//      Header.SalesDocumentType         as SalesOrderType,
//      Qty.Plant                        as Plant,
//      Header.SalesOrganization,
//      Header.DistributionChannel,
//      Header.OrganizationDivision,
//      Header.SoldToParty,
//      Header._SoldToParty.CustomerName as SoldToPartyName,
//
//      @Semantics.amount.currencyCode: 'TransactionCurrency'
//      Header.TotalNetAmount,
//      Header.TransactionCurrency,
//
//      Header.OverallSDProcessStatus    as OverallStatus,
//      Header.OverallDeliveryStatus     as DeliveryStatus,
//
//      Qty.OrderQuantity,
//      Qty.PendingQuantity,
//      Qty.PendingQuantityInBaseUnit,
//      Qty.SalesUnit,
//      Qty.BaseUnit,
//      Qty.SalesUnitToBaseNmrtr,
//      Qty.SalesUnitToBaseDnmntr,
//      Qty.OrderQuantityInBaseUnit,
//
//      Header.SalesDocumentDate         as SalesDocumentdate,
//      cast('' as abap.dats)            as DeliveryDate,
//      cast('' as abap.char(1))         as pstatus,
//      cast('' as abap.char(1))         as goods
//}
//where
//      Header.SalesOrganization     <> '1000'
//  and Header.OverallDeliveryStatus <> 'C'
//
//union all
//
//select from       I_SalesDocument as Header
//  inner join      ZI_DS_DEL       as Del on Header.SalesDocument = Del.SalesOrder
//  left outer join ZI_DS_QTY       as Qi  on  Qi.SalesOrder     = Del.SalesOrder
//                                         and Qi.SalesOrderItem = Del.SalesOrderItem
//  left outer join ZI_DS_DEL_TOTAL as Dt  on  Dt.SalesOrder     = Del.SalesOrder
//                                         and Dt.SalesOrderItem = Del.SalesOrderItem
//{
//  key Header.SalesDocument             as SalesOrder,
//  key Del.SalesOrderItem               as SalesOrderItem,
//  key Del.Delivery                     as Delivery,
//
//      Header.SalesDocumentType         as SalesOrderType,
//      Del.Plant                        as Plant,
//      Header.SalesOrganization,
//      Header.DistributionChannel,
//      Header.OrganizationDivision,
//      Header.SoldToParty,
//      Header._SoldToParty.CustomerName as SoldToPartyName,
//      Header.TotalNetAmount,
//      Header.TransactionCurrency,
//
//      Header.OverallSDProcessStatus    as OverallStatus,
//      Header.OverallDeliveryStatus     as DeliveryStatus,
//
//      Del.DeliveryQuantity             as OrderQuantity,
//
//      // real open balance of THIS item: order - delivered, floored at 0
//      cast( case when coalesce( Qi.OrderQuantity, 0 ) > coalesce( Dt.TotalDeliveredQuantity, 0 )
//                 then coalesce( Qi.OrderQuantity, 0 ) - coalesce( Dt.TotalDeliveredQuantity, 0 )
//                 else 0 end
//            as abap.dec(23,3) )        as PendingQuantity,
//
//      cast( case when coalesce( Qi.OrderQuantityInBaseUnit, 0 ) > coalesce( Dt.TotalDeliveredQtyInBaseUnit, 0 )
//                 then coalesce( Qi.OrderQuantityInBaseUnit, 0 ) - coalesce( Dt.TotalDeliveredQtyInBaseUnit, 0 )
//                 else 0 end
//            as abap.dec(23,3) )        as PendingQuantityInBaseUnit,
//
//      Del.DeliveryUnit                 as SalesUnit,
//      Del.BaseUnit                     as BaseUnit,
//      Del.SalesUnitToBaseNmrtr,
//      Del.SalesUnitToBaseDnmntr,
//      Del.DeliveryQuantityInBaseUnit   as OrderQuantityInBaseUnit,
//      Header.SalesDocumentDate         as SalesDocumentdate,
//      Del.PostingDate                  as DeliveryDate,
//      Del.pstatus,
//      Del.goods
//}
//where
//  Header.SalesOrganization <> '1000'
////  and(
////       Del.goods                is null
////    or Del.goods                <> 'C'
////  )




//@AccessControl.authorizationCheck: #NOT_REQUIRED
//@EndUserText.label: 'Sales Order Header'
//@Metadata.ignorePropagatedAnnotations: true
//
//define view entity ZI_SalesOrderHeader
//
//  as select from I_SalesDocument as Header
//    inner join   ZI_DS_QTY_SO    as Qty on Header.SalesDocument = Qty.SalesOrder
//{
//  key Header.SalesDocument             as SalesOrder,
//  key cast('' as abap.char(6))         as SalesOrderItem,
//  key cast('' as abap.char(10))        as Delivery,
//
//      Header.SalesDocumentType         as SalesOrderType,
//      Qty.Plant                        as Plant,
//      Header.SalesOrganization,
//      Header.DistributionChannel,
//      Header.OrganizationDivision,
//      Header.SoldToParty,
//      Header._SoldToParty.CustomerName as SoldToPartyName,
//
//      @Semantics.amount.currencyCode: 'TransactionCurrency'
//      Header.TotalNetAmount,
//      Header.TransactionCurrency,
//
//      Header.OverallSDProcessStatus    as OverallStatus,
//      Header.OverallDeliveryStatus     as DeliveryStatus,
//
//      Qty.OrderQuantity,
//      Qty.PendingQuantity,
//      Qty.PendingQuantityInBaseUnit,
//      Qty.SalesUnit,
//      Qty.BaseUnit,
//      Qty.SalesUnitToBaseNmrtr,
//      Qty.SalesUnitToBaseDnmntr,
//      Qty.OrderQuantityInBaseUnit,
//
//      Header.SalesDocumentDate         as SalesDocumentdate,
//      cast('' as abap.dats)            as DeliveryDate,
//      cast('' as abap.char(1))         as pstatus,
//      cast('' as abap.char(1))         as goods
//}
//where
//      Header.SalesOrganization     <> '1000'
//  and Header.OverallDeliveryStatus <> 'C'
//
//union all
//
//select from       I_SalesDocument as Header
//  inner join      ZI_DS_DEL       as Del on Header.SalesDocument = Del.SalesOrder
//  left outer join ZI_DS_QTY       as Qi  on  Qi.SalesOrder     = Del.SalesOrder
//                                         and Qi.SalesOrderItem = Del.SalesOrderItem
//  left outer join ZI_DS_DEL_TOTAL as Dt  on  Dt.SalesOrder     = Del.SalesOrder
//                                         and Dt.SalesOrderItem = Del.SalesOrderItem
//{
//  key Header.SalesDocument             as SalesOrder,
//  key Del.SalesOrderItem               as SalesOrderItem,
//  key Del.Delivery                     as Delivery,
//
//      Header.SalesDocumentType         as SalesOrderType,
//      Del.Plant                        as Plant,
//      Header.SalesOrganization,
//      Header.DistributionChannel,
//      Header.OrganizationDivision,
//      Header.SoldToParty,
//      Header._SoldToParty.CustomerName as SoldToPartyName,
//      Header.TotalNetAmount,
//      Header.TransactionCurrency,
//
//      Header.OverallSDProcessStatus    as OverallStatus,
//      Header.OverallDeliveryStatus     as DeliveryStatus,
//
//      Del.DeliveryQuantity             as OrderQuantity,
//
//      // real open balance of THIS item: order - delivered, floored at 0
//      cast( case when coalesce( Qi.OrderQuantity, 0 ) > coalesce( Dt.TotalDeliveredQuantity, 0 )
//                 then coalesce( Qi.OrderQuantity, 0 ) - coalesce( Dt.TotalDeliveredQuantity, 0 )
//                 else 0 end
//            as abap.dec(23,3) )        as PendingQuantity,
//
//      cast( case when coalesce( Qi.OrderQuantityInBaseUnit, 0 ) > coalesce( Dt.TotalDeliveredQtyInBaseUnit, 0 )
//                 then coalesce( Qi.OrderQuantityInBaseUnit, 0 ) - coalesce( Dt.TotalDeliveredQtyInBaseUnit, 0 )
//                 else 0 end
//            as abap.dec(23,3) )        as PendingQuantityInBaseUnit,
//
//      Del.DeliveryUnit                 as SalesUnit,
//      Del.BaseUnit                     as BaseUnit,
//      Del.SalesUnitToBaseNmrtr,
//      Del.SalesUnitToBaseDnmntr,
//      Del.DeliveryQuantityInBaseUnit   as OrderQuantityInBaseUnit,
//      Header.SalesDocumentDate         as SalesDocumentdate,
//      Del.PostingDate                  as DeliveryDate,
//      Del.pstatus,
//      Del.goods
//}
//where
//  Header.SalesOrganization <> '1000'
////  and(
////       Del.goods                is null
////    or Del.goods                <> 'C'
////  )




//commented on 02.12.2026 c-dex


@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Sales Order Header'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZI_SalesOrderHeader
  as select from I_SalesDocument as Header
    inner join   ZI_DS_QTY_SO    as Qty on Header.SalesDocument = Qty.SalesOrder
{
  key Header.SalesDocument                       as SalesOrder,
  key cast( Qty.SalesOrderItem as abap.char(6) ) as SalesOrderItem,
  key cast( '' as abap.char(10) )                as Delivery,
  key cast( '000000' as abap.numc(6) )           as DeliveryItem,

      Header.SalesDocumentType                   as SalesOrderType,
      Qty.Plant,
      Header.SalesOrganization,
      Header.DistributionChannel,
      Header.OrganizationDivision,
      Header.SoldToParty,
      Header._SoldToParty.CustomerName           as SoldToPartyName,

      @Semantics.amount.currencyCode: 'TransactionCurrency'
      Header.TotalNetAmount,
      Header.TransactionCurrency,
      Header.OverallSDProcessStatus              as OverallStatus,
      Header.OverallDeliveryStatus               as DeliveryStatus,

      Qty.OrderQuantity,
      Qty.PendingQuantity,
      Qty.PendingQuantityInBaseUnit,
      Qty.SalesUnit,
      Qty.BaseUnit,
      Qty.SalesUnitToBaseNmrtr,
      Qty.SalesUnitToBaseDnmntr,
      Qty.OrderQuantityInBaseUnit,
      Header.SalesDocumentDate                   as SalesDocumentdate,
      cast( '00000000' as abap.dats )            as DeliveryDate,
      cast( '' as abap.char(1) )                 as pstatus,
      cast( '' as abap.char(1) )                 as goods
}
where
  Header.SalesOrganization <> '1000'

union all

select from  I_SalesDocument as Header
  inner join ZI_DS_DEL       as Del on Header.SalesDocument = Del.SalesOrder
{
  key Header.SalesDocument             as SalesOrder,
  key Del.SalesOrderItem,
  key Del.Delivery,
  key Del.DeliveryItem,

      Header.SalesDocumentType         as SalesOrderType,
      Del.Plant,
      Header.SalesOrganization,
      Header.DistributionChannel,
      Header.OrganizationDivision,
      Header.SoldToParty,
      Header._SoldToParty.CustomerName as SoldToPartyName,
      Header.TotalNetAmount,
      Header.TransactionCurrency,
      Header.OverallSDProcessStatus    as OverallStatus,
      Header.OverallDeliveryStatus     as DeliveryStatus,

      Del.DeliveryQuantity             as OrderQuantity,
      cast( 0 as abap.dec(23,3) )      as PendingQuantity,
      cast( 0 as abap.dec(23,3) )      as PendingQuantityInBaseUnit,
      Del.DeliveryUnit                 as SalesUnit,
      Del.BaseUnit,
      Del.SalesUnitToBaseNmrtr,
      Del.SalesUnitToBaseDnmntr,
      Del.DeliveryQuantityInBaseUnit   as OrderQuantityInBaseUnit,
      Header.SalesDocumentDate         as SalesDocumentdate,
      Del.PostingDate                  as DeliveryDate,
      Del.pstatus,
      Del.goods
}
where
  Header.SalesOrganization <> '1000'
