@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'interface for dispatch summerised data'
@Metadata.ignorePropagatedAnnotations: true
define view entity zi_dispatch_get_summerised
  as select from    I_SalesDocument as Header

    inner join      ZI_DS_QTY       as Qty on Header.SalesDocument = Qty.SalesOrder

    left outer join ZI_DS_DEL_TOTAL as Del on Header.SalesDocument = Del.SalesOrder

{
  key Header.SalesDocument             as SalesOrder,

  key cast(
        '' as abap.char(10)
      )                                as Delivery,

      Header.SalesDocumentType         as SalesOrderType,

      Qty.Plant                        as Plant,

      Header.SalesOrganization,
      Header.DistributionChannel,
      Header.OrganizationDivision,
      Header.SoldToParty,

      Header._SoldToParty.CustomerName as SoldToPartyName,

      @Semantics.amount.currencyCode: 'TransactionCurrency'
      Header.TotalNetAmount,

      Header.TransactionCurrency,

      Header.OverallSDProcessStatus    as OverallStatus,
      Header.OverallDeliveryStatus     as DeliveryStatus,

      Qty.OrderQuantity,

      cast(
        Qty.OrderQuantity -
        coalesce(
          Del.TotalDeliveredQuantity,
          0
        )
        as abap.dec(23,3)
      )                                as PendingQuantity,

      Header.SalesDocumentDate         as PostingDate,
      cast(
        '' as abap.char(1)
      )                                as pstatus,

      cast(
        '' as abap.char(1)
      )                                as goods
}

where
      Header.SalesOrganization     <> '1000'

  and Header.OverallDeliveryStatus <> 'C'

  and Qty.OrderQuantity            >  coalesce(
                                        Del.TotalDeliveredQuantity,
                                        0
                                      )

union all


select from  I_SalesDocument as Header

  inner join ZI_DS_DEL       as Del on Header.SalesDocument = Del.SalesOrder

{
  key Header.SalesDocument             as SalesOrder,

  key Del.Delivery,

      Header.SalesDocumentType         as SalesOrderType,

      Del.Plant                        as Plant,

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

      Del.DeliveryQuantity             as PendingQuantity,

      Header.SalesDocumentDate         as PostingDate,
      Del.pstatus,
      Del.goods
}

where
  Header.SalesOrganization <> '1000'
//  and Del.goods <> 'C'
