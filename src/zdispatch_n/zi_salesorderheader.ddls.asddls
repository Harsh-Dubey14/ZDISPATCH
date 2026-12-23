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
  key Header.SalesDocument                                                                     as SalesOrder,
  key cast( '' as abap.char(10) )                                                              as Delivery,

      Header.SalesDocumentType                                                                 as SalesOrderType,
      case when min( Qty.Plant ) = max( Qty.Plant ) then max( Qty.Plant ) else '' end          as Plant,
      Header.SalesOrganization,
      Header.DistributionChannel,
      Header.OrganizationDivision,
      Header.SoldToParty,
      Header._SoldToParty.CustomerName                                                         as SoldToPartyName,

      @Semantics.amount.currencyCode: 'TransactionCurrency'
      Header.TotalNetAmount,
      Header.TransactionCurrency,
      Header.OverallSDProcessStatus                                                            as OverallStatus,
      Header.OverallDeliveryStatus                                                             as DeliveryStatus,

      cast( sum( Qty.OrderQuantity ) as abap.dec(23,3) )                                       as OrderQuantity,
      cast( sum( Qty.PendingQuantity ) as abap.dec(23,3) )                                     as PendingQuantity,
      cast( sum( Qty.PendingQuantityInBaseUnit ) as abap.dec(23,3) )                           as PendingQuantityInBaseUnit,
      Qty.SalesUnit                                                                            as SalesUnit,
      Qty.BaseUnit as BaseUnit,
      cast( sum( Qty.OrderQuantityInBaseUnit ) as abap.dec(23,3) )                             as OrderQuantityInBaseUnit,
      Header.SalesDocumentDate                                                                 as SalesDocumentdate,
      cast( '00000000' as abap.dats )                                                          as DeliveryDate,
      cast( '' as abap.char(1) )                                                               as pstatus,
      cast( '' as abap.char(1) )                                                               as goods
}
where
  Header.SalesOrganization <> '1000'
group by
  Header.SalesDocument,
  Header.SalesDocumentType,
  Header.SalesOrganization,
  Header.DistributionChannel,
  Qty.SalesUnit,
  Qty.BaseUnit,
  Header.OrganizationDivision,
  Header.SoldToParty,
  Header._SoldToParty.CustomerName,
  Header.TotalNetAmount,
  Header.TransactionCurrency,
  Header.OverallSDProcessStatus,
  Header.OverallDeliveryStatus,
  Header.SalesDocumentDate

union all

select from  I_SalesDocument as Header
  inner join ZI_DS_DEL       as Del on Header.SalesDocument = Del.SalesOrder
{
  key Header.SalesDocument                                                                 as SalesOrder,
  key Del.Delivery,

      Header.SalesDocumentType                                                             as SalesOrderType,
      max( Del.Plant )                                                                     as Plant,
      Header.SalesOrganization,
      Header.DistributionChannel,
      Header.OrganizationDivision,
      Header.SoldToParty,
      Header._SoldToParty.CustomerName                                                     as SoldToPartyName,
      Header.TotalNetAmount,
      Header.TransactionCurrency,
      Header.OverallSDProcessStatus                                                        as OverallStatus,
      Header.OverallDeliveryStatus                                                         as DeliveryStatus,

      cast( sum( Del.DeliveryQuantity ) as abap.dec(23,3) )                                as OrderQuantity,
      cast( 0 as abap.dec(23,3) )                                                          as PendingQuantity,
      cast( 0 as abap.dec(23,3) )                                                          as PendingQuantityInBaseUnit,
      Del.DeliveryUnit                                                                     as SalesUnit,
      Del.BaseUnit                                                                         as BaseUnit,
      cast( sum( Del.DeliveryQuantityInBaseUnit ) as abap.dec(23,3) )                      as OrderQuantityInBaseUnit,
      Header.SalesDocumentDate                                                             as SalesDocumentdate,
      max( Del.PostingDate )                                                               as DeliveryDate,
      case when min( Del.pstatus ) = 'C' and max( Del.pstatus ) = 'C' then 'C' else '' end as pstatus,
      case when min( Del.goods ) = 'C' and max( Del.goods ) = 'C' then 'C' else '' end     as goods
}
where
  Header.SalesOrganization <> '1000'
group by
  Del.Delivery,
  Header.SalesDocument,
  Header.SalesDocumentType,
  Header.SalesOrganization,
  Header.DistributionChannel,
  Del.BaseUnit,
  Header.OrganizationDivision,
  Header.SoldToParty,
  Del.DeliveryUnit,
  Header._SoldToParty.CustomerName,
  Header.TotalNetAmount,
  Header.TransactionCurrency,
  Header.OverallSDProcessStatus,
  Header.OverallDeliveryStatus,
  Header.SalesDocumentDate
