//@AccessControl.authorizationCheck: #NOT_REQUIRED
//@EndUserText.label: 'Dispatch Delivery Aggregation'
//@Metadata.ignorePropagatedAnnotations: true
//define view entity ZI_DS_DEL
//  as select from    I_DeliveryDocumentItem   as di
//    left outer join I_DeliveryPickViewHeader as dh     on dh.DeliveryDocument = di.DeliveryDocument
//    left outer join I_ProductUnitsOfMeasure  as DelUom on  DelUom.Product         = di.Material
//                                                       and DelUom.AlternativeUnit = di.DeliveryQuantityUnit
//{
//  key cast( di.ReferenceSDDocument     as abap.char(10) )                              as SalesOrder,
//  key cast( di.ReferenceSDDocumentItem as abap.char(6)  )                              as SalesOrderItem,
//  key di.DeliveryDocument                                                              as Delivery,
//
//      // material + units: in GROUP BY, selected raw, keep native type
//      di.Material                                                                      as Material,
//      di.DeliveryQuantityUnit                                                          as DeliveryUnit,
//      di.BaseUnit                                                                      as BaseUnit,
//
//      max( di.Plant )                                                                  as Plant,
//
//      cast( sum( get_numeric_value( di.ActualDeliveryQuantity ) ) as abap.dec(23,3) )  as DeliveryQuantity,
//
//      // 1 DeliveryUnit = ( Numerator / Denominator ) BaseUnit
//      // factors are constant per group -> max() just returns that constant
//      max( cast( get_numeric_value( DelUom.QuantityNumerator )   as abap.dec(13,3) ) ) as SalesUnitToBaseNmrtr,
//      max( cast( get_numeric_value( DelUom.QuantityDenominator ) as abap.dec(13,3) ) ) as SalesUnitToBaseDnmntr,
//
//      // delivered quantity in base unit = sum(qty) * (num / den)
//      cast(   cast( sum( get_numeric_value( di.ActualDeliveryQuantity ) ) as abap.dec(13,3) )
//            * cast( division(
//                      max( cast( get_numeric_value( DelUom.QuantityNumerator )   as abap.dec(13,3) ) ),
//                      max( cast( get_numeric_value( DelUom.QuantityDenominator ) as abap.dec(13,3) ) ),
//                      6 )
//                    as abap.dec(16,6) )
//            as abap.dec(23,3) )                                                        as DeliveryQuantityInBaseUnit,
//      max( di.CreationDate )                                                           as PostingDate,
//      max( dh.OverallPickingStatus )                                                   as pstatus,
//      max( dh.OverallGoodsMovementStatus )                                             as goods
//}
//where
//  di.ReferenceSDDocument <> ''
//group by
//  di.ReferenceSDDocument,
//  di.ReferenceSDDocumentItem,
//  di.DeliveryDocument,
//  di.Material,
//  di.DeliveryQuantityUnit,
//  di.BaseUnit


//commented on 02.12.2026 for c-dex


@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Dispatch Delivery Aggregation'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZI_DS_DEL
  as select from    I_DeliveryDocumentItem as Parent
  // A batch split moves delivery quantity from the main item into subitems.
    inner join      I_DeliveryDocumentItem as Item   on Item.DeliveryDocument           = Parent.DeliveryDocument
                                                     and(
                                                       Item.DeliveryDocumentItem        = Parent.DeliveryDocumentItem
                                                       or Item.HigherLvlItmOfBatSpltItm = Parent.DeliveryDocumentItem
                                                     )
    left outer join I_DeliveryDocument     as Header on Header.DeliveryDocument = Item.DeliveryDocument
{
  key Parent.ReferenceSDDocument                                                              as SalesOrder,
  key Parent.ReferenceSDDocumentItem                                                          as SalesOrderItem,
  key Item.DeliveryDocument                                                                   as Delivery,
  key Parent.DeliveryDocumentItem                                                             as DeliveryItem,

      Parent.Material                                                                         as Material,
      Parent.DeliveryQuantityUnit                                                             as DeliveryUnit,
      Parent.BaseUnit                                                                         as BaseUnit,
      max( Parent.Plant )                                                                     as Plant,

      cast( sum(
        case when Item.DeliveryQuantityUnit = Parent.DeliveryQuantityUnit
             then get_numeric_value( Item.ActualDeliveryQuantity )
             when Parent.DeliveryToBaseQuantityNmrtr > 0 and Parent.DeliveryToBaseQuantityDnmntr > 0
             then get_numeric_value( Item.ActualDeliveredQtyInBaseUnit )
                  * Parent.DeliveryToBaseQuantityDnmntr / Parent.DeliveryToBaseQuantityNmrtr
             else abap.decfloat34'0' end ) as abap.dec(23,3) )                                as DeliveryQuantity,

      cast( sum( get_numeric_value( Item.ActualDeliveredQtyInBaseUnit ) ) as abap.dec(23,3) ) as DeliveryQuantityInBaseUnit,

      cast( sum(
        case when Item.Batch = '' then abap.decfloat34'0'
             when Item.DeliveryQuantityUnit = Parent.DeliveryQuantityUnit
             then get_numeric_value( Item.ActualDeliveryQuantity )
             when Parent.DeliveryToBaseQuantityNmrtr > 0 and Parent.DeliveryToBaseQuantityDnmntr > 0
             then get_numeric_value( Item.ActualDeliveredQtyInBaseUnit )
                  * Parent.DeliveryToBaseQuantityDnmntr / Parent.DeliveryToBaseQuantityNmrtr
             else abap.decfloat34'0' end ) as abap.dec(23,3) )                                as WithBatchQuantity,

      cast( sum( case when Item.Batch <> '' then get_numeric_value( Item.ActualDeliveredQtyInBaseUnit )
                      else abap.decfloat34'0' end ) as abap.dec(23,3) )                       as WithBatchQuantityInBaseUnit,

      cast( max( Parent.DeliveryToBaseQuantityNmrtr )
            as abap.dec(13,3) )                                                               as SalesUnitToBaseNmrtr,
      cast( max( Parent.DeliveryToBaseQuantityDnmntr )
            as abap.dec(13,3) )                                                               as SalesUnitToBaseDnmntr,
      max( Parent.CreationDate )                                                              as PostingDate,
      coalesce( max( Header.OverallPickingStatus ), '' )                                      as pstatus,
      coalesce( max( Header.OverallGoodsMovementStatus ), '' )                                as goods
}
where
      Parent.ReferenceSDDocument      <> ''
  and Parent.HigherLvlItmOfBatSpltItm =  '000000'
group by
  Parent.ReferenceSDDocument,
  Parent.ReferenceSDDocumentItem,
  Item.DeliveryDocument,
  Parent.DeliveryDocumentItem,
  Parent.Material,
  Parent.DeliveryQuantityUnit,
  Parent.BaseUnit
