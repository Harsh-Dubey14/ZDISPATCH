@EndUserText.label: 'Dispatch Available Stock'
@AccessControl.authorizationCheck: #NOT_REQUIRED
@Metadata.ignorePropagatedAnnotations: true

define view entity ZI_DS_STOCK
  as select from I_StockQuantityCurrentValue_2(
                   P_DisplayCurrency: 'INR'
                 ) as s
{
  key s.Product as Product,
  key s.Plant   as Plant,

      cast(
        sum(
          get_numeric_value(
            s.MatlWrhsStkQtyInMatlBaseUnit
          )
        )
        as abap.dec(18,3)
      )         as AvailableQty
}
where
  s.ValuationAreaType = '3'
group by
  s.Product,
  s.Plant
