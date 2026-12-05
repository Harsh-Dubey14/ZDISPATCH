
@EndUserText.label: 'Dispatch Sales Base'
@AccessControl.authorizationCheck: #NOT_REQUIRED
@Metadata.ignorePropagatedAnnotations: true

define view entity ZI_DS_SALES_BASE
  as select from I_SalesDocumentItem as s

    left outer join ZI_DS_DELIVERED as d
      on  d.SalesOrder     = s.SalesDocument
      and d.SalesOrderItem = s.SalesDocumentItem

    left outer join ZI_DS_STOCK as st
      on  st.Product = s.Product
      and st.Plant   = s.Plant

    left outer join ZI_DS_PICKQTY as p
      on  p.Product = s.Product
      and p.Plant   = s.Plant

    left outer join I_ProductUnitsOfMeasure as u
      on  u.Product         = s.Product
      and u.AlternativeUnit = 'BAG'

    left outer join I_BusinessPartner as bp
      on bp.BusinessPartner = s.SoldToParty

{
  key s.SalesDocument     as SalesOrder,
  key s.SalesDocumentItem as SalesOrderItem,

      s.Product,
      s.Plant,

      s.YY1_Color1_SDI    as Color,
      s.YY1_Size1_SDI     as ZSize,

      cast(
        get_numeric_value( s.OrderQuantity )
        as abap.dec(13,3)
      ) as OrderQty,

      cast(
        coalesce(
          st.AvailableQty,
          cast( 0 as abap.dec(18,3) )
        )
        as abap.dec(13,3)
      ) as AvailableQty,

      case
        when u.QuantityNumerator > 0
        then
          cast(
            division(
              cast(
                coalesce(
                  st.AvailableQty,
                  cast( 0 as abap.dec(18,3) )
                )
                as abap.dec(18,3)
              ),
              cast(
                u.QuantityNumerator
                as abap.dec(8,0)
              ),
              3
            )
            as abap.dec(13,3)
          )
        else
          cast( 0 as abap.dec(13,3) )
      end as AvailableQtybg,

      case
        when
          get_numeric_value( s.OrderQuantity )
          -
          coalesce(
            d.DeliveredQty,
            cast( 0 as abap.dec(18,3) )
          ) > 0
        then
          cast(
            get_numeric_value( s.OrderQuantity )
            -
            coalesce(
              d.DeliveredQty,
              cast( 0 as abap.dec(18,3) )
            )
            as abap.dec(13,3)
          )
        else
          cast( 0 as abap.dec(13,3) )
      end as PendingQty,

      s.SoldToParty as Customer,

      bp.BusinessPartnerFullName as CustomerName,

      s.OrderQuantityUnit as ZUnit,

      cast(
        coalesce(
          p.ZWBQty,
          cast( 0 as abap.dec(18,3) )
        )
        as abap.dec(13,3)
      ) as ZWBQty,

      cast(
        coalesce(
          p.ZWOBQty,
          cast( 0 as abap.dec(18,3) )
        )
        as abap.dec(13,3)
      ) as ZWOBQty
}
