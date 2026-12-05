@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'base view for dispatch sales'
@Metadata.ignorePropagatedAnnotations: true
define view entity zi_sdispatch_sales_base
  as select from    I_SalesDocumentItem      as so

    left outer join I_SalesDocument          as sh    on sh.SalesDocument = so.SalesDocument

    left outer join I_BusinessPartner        as bp    on bp.BusinessPartner = so.SoldToParty

    left outer join I_DeliveryDocumentItem   as saved on  saved.ReferenceSDDocument     = so.SalesDocument
                                                      and saved.ReferenceSDDocumentItem = so.SalesDocumentItem
                                                      and saved.Batch                   is initial


  // Existing saved dispatch records
    left outer join I_DeliveryDocument       as ds    on ds.DeliveryDocument = saved.DeliveryDocument


  // Overall delivery header statuses
    left outer join I_DeliveryPickViewHeader as dh    on dh.DeliveryDocument = ds.DeliveryDocument

  // Existing saved quantities

  // Current stock
    left outer join I_StockQuantityCurrentValue_2(
                    P_DisplayCurrency: 'INR'
                    )                        as stk   on  stk.Product           = so.Product
                                                      and stk.Plant             = so.Plant
                                                      and stk.ValuationAreaType = '3'

  // BAG conversion
    left outer join I_ProductUnitsOfMeasure  as uom   on  uom.Product         = so.Product
                                                      and uom.AlternativeUnit = 'BAG'

  // Include open deliveries for this product/plant
  // and deliveries referencing the current sales item.
    left outer join I_DeliveryDocumentItem   as oi    on  oi.Product                      =  so.Product
                                                      and oi.Plant                        =  so.Plant
                                                      and (
                                                         oi.GoodsMovementStatus           <> 'C'
                                                         or(
                                                           oi.ReferenceSDDocument         =  so.SalesDocument
                                                           and oi.ReferenceSDDocumentItem =  so.SalesDocumentItem
                                                         )
                                                       )

{
      // ==================================================
      // 1. Original keys
      // ==================================================

  key cast(
        so.SalesDocument as abap.char(10)
      )                     as SalesOrder,

  key cast(
        so.SalesDocumentItem as abap.char(6)
      )                     as SalesOrderItem,

  key cast(
        coalesce( ds.DeliveryDocument, '' )
        as abap.char(10)
      )                     as delivery,


      // ==================================================
      // 2. Delivery details
      // ==================================================

      cast(
        coalesce( saved.DeliveryDocumentItem, '000000' )
        as abap.numc(6)
      )                     as DeliveryItem,


      // ==================================================
      // 3. Product details
      // ==================================================
      so.CreationDate       as PostingDate,
      cast(
        so.Product as abap.char(40)
      )                     as Product,

      cast(
        so.YY1_Color1_SDI as abap.char(20)
      )                     as Color,

      cast(
        so.YY1_Size1_SDI as abap.char(20)
      )                     as ZSize,

      cast(
        so.Plant as abap.char(4)
      )                     as Plant,


      // ==================================================
      // 4. Sales order quantity
      // ==================================================

      cast(
        get_numeric_value( so.OrderQuantity )
        as abap.dec(13,3)
      )                     as OrderQty,


      // ==================================================
      // 5. Available quantity
      //
      // Stock records are repeated for every matching
      // delivery item.
      //
      // Therefore:
      // SUM(stock) / number of distinct delivery items
      // ==================================================

      cast(
        division(
          cast(
            coalesce(
              sum(
                get_numeric_value(
                  stk.MatlWrhsStkQtyInMatlBaseUnit
                )
              ),
              0
            )
            as abap.dec(23,3)
          ),

          cast(
            case
              when count(
                distinct concat(
                  oi.DeliveryDocument,
                  oi.DeliveryDocumentItem
                )
              ) = 0
              then 1
              else count(
                distinct concat(
                  oi.DeliveryDocument,
                  oi.DeliveryDocumentItem
                )
              )
            end
            as abap.dec(15,0)
          ),

          3
        )
        as abap.dec(13,3)
      )                     as AvailableQty,


      // ==================================================
      // 6. Available quantity in BAG
      //
      // Available stock / BAG numerator
      // ==================================================

      case
        when uom.QuantityNumerator > 0

        then cast(
          division(
            division(
              cast(
                coalesce(
                  sum(
                    get_numeric_value(
                      stk.MatlWrhsStkQtyInMatlBaseUnit
                    )
                  ),
                  0
                )
                as abap.dec(23,3)
              ),

              cast(
                case
                  when count(
                    distinct concat(
                      oi.DeliveryDocument,
                      oi.DeliveryDocumentItem
                    )
                  ) = 0
                  then 1
                  else count(
                    distinct concat(
                      oi.DeliveryDocument,
                      oi.DeliveryDocumentItem
                    )
                  )
                end
                as abap.dec(15,0)
              ),

              3
            ),

            cast(
              uom.QuantityNumerator
              as abap.dec(15,0)
            ),

            3
          )
          as abap.dec(13,3)
        )

        else cast( 0 as abap.dec(13,3) )

      end                   as AvailableQtybg,


      // ==================================================
      // 7. Pending quantity
      //
      // Order quantity - delivered quantity
      //
      // The delivery-item total must be divided by
      // the number of matching stock records.
      // ==================================================

      case

        when cast(
               get_numeric_value( so.OrderQuantity )
               as abap.dec(23,3)
             )
             >
             division(

               cast(
                 coalesce(
                   sum(
                     case
                       when oi.ReferenceSDDocument =
                            so.SalesDocument
                        and oi.ReferenceSDDocumentItem =
                            so.SalesDocumentItem

                       then get_numeric_value(
                              oi.ActualDeliveryQuantity
                            )

                       else abap.decfloat34'0'
                     end
                   ),
                   0
                 )
                 as abap.dec(23,3)
               ),

               division(
                 cast(
                   count(*)
                   as abap.dec(15,0)
                 ),

                 cast(
                   case
                     when count(
                       distinct concat(
                         oi.DeliveryDocument,
                         oi.DeliveryDocumentItem
                       )
                     ) = 0
                     then 1
                     else count(
                       distinct concat(
                         oi.DeliveryDocument,
                         oi.DeliveryDocumentItem
                       )
                     )
                   end
                   as abap.dec(15,0)
                 ),

                 0
               ),

               3
             )

        then cast(

          cast(
            get_numeric_value( so.OrderQuantity )
            as abap.dec(23,3)
          )

          -

          division(

            cast(
              coalesce(
                sum(
                  case
                    when oi.ReferenceSDDocument =
                         so.SalesDocument
                     and oi.ReferenceSDDocumentItem =
                         so.SalesDocumentItem

                    then get_numeric_value(
                           oi.ActualDeliveryQuantity
                         )

                    else abap.decfloat34'0'
                  end
                ),
                0
              )
              as abap.dec(23,3)
            ),

            division(
              cast(
                count(*)
                as abap.dec(15,0)
              ),

              cast(
                case
                  when count(
                    distinct concat(
                      oi.DeliveryDocument,
                      oi.DeliveryDocumentItem
                    )
                  ) = 0
                  then 1
                  else count(
                    distinct concat(
                      oi.DeliveryDocument,
                      oi.DeliveryDocumentItem
                    )
                  )
                end
                as abap.dec(15,0)
              ),

              0
            ),

            3
          )

          as abap.dec(13,3)
        )

        else cast( 0 as abap.dec(13,3) )

      end                   as PendingQty,


      // ==================================================
      // 8. Dispatch quantity
      //
      // No calculation exists in the supplied ZCL_SALES.
      // ==================================================

      cast(
        0 as abap.dec(13,3)
      )                     as DISQty,


      // ==================================================
      // 9. Customer details
      // ==================================================

      cast(
        so.SoldToParty as abap.char(10)
      )                     as Customer,

      cast(
        bp.BusinessPartnerFullName
        as abap.char(80)
      )                     as CustomerName,

      cast(
        sh.SalesOrganization as abap.char(4)
      )                     as SalesOrg,


      // ==================================================
      // 10. Dispatch action
      // ==================================================

      //      cast(
      //        coalesce( ds.action, '' )
      //        as abap.char(10)
      //      )                    as action,


      // ==================================================
      // 11. ZWB quantity
      //
      // Open delivery items with completed picking.
      // Correct for multiplication by stock records.
      // ==================================================

      cast(
        division(

          cast(
            coalesce(
              sum(
                case
                  when oi.GoodsMovementStatus <> 'C'
                   and oi.PickingStatus = 'C'

                  then get_numeric_value(
                         oi.ActualDeliveryQuantity
                       )

                  else abap.decfloat34'0'
                end
              ),
              0
            )
            as abap.dec(23,3)
          ),

          division(

            cast(
              count(*)
              as abap.dec(15,0)
            ),

            cast(
              case
                when count(
                  distinct concat(
                    oi.DeliveryDocument,
                    oi.DeliveryDocumentItem
                  )
                ) = 0
                then 1
                else count(
                  distinct concat(
                    oi.DeliveryDocument,
                    oi.DeliveryDocumentItem
                  )
                )
              end
              as abap.dec(15,0)
            ),

            0
          ),

          3
        )
        as abap.dec(13,3)
      )                     as zwbqty,


      // ==================================================
      // 12. ZWOB quantity
      //
      // Open delivery items without completed picking.
      // ==================================================

      cast(
        division(

          cast(
            coalesce(
              sum(
                case
                  when oi.GoodsMovementStatus <> 'C'
                   and oi.PickingStatus <> 'C'

                  then get_numeric_value(
                         oi.ActualDeliveryQuantity
                       )

                  else abap.decfloat34'0'
                end
              ),
              0
            )
            as abap.dec(23,3)
          ),

          division(

            cast(
              count(*)
              as abap.dec(15,0)
            ),

            cast(
              case
                when count(
                  distinct concat(
                    oi.DeliveryDocument,
                    oi.DeliveryDocumentItem
                  )
                ) = 0
                then 1
                else count(
                  distinct concat(
                    oi.DeliveryDocument,
                    oi.DeliveryDocumentItem
                  )
                )
              end
              as abap.dec(15,0)
            ),

            0
          ),

          3
        )
        as abap.dec(13,3)
      )                     as zwobqty,


      // ==================================================
      // 13. Unit and saved quantity
      // ==================================================

      so.OrderQuantityUnit  as zunit,

      cast(
        coalesce(
          saved.ActualDeliveryQuantity,
          cast( 0 as abap.dec(13,3) )
        )
        as abap.dec(13,3)
      )                     as zqty,


      // ==================================================
      // 14. Overall delivery HEADER statuses
      // ==================================================

      cast(
        coalesce(
          dh.OverallPickingStatus,
          ''
        )
        as abap.char(1)
      )                     as pstatus,

      cast(
        coalesce(
          dh.OverallGoodsMovementStatus,
          ''
        )
        as abap.char(1)
      )                     as goods,
      uom.QuantityNumerator as BagToPcRate
}
where
     so.SalesOrganization = '2000'
  or so.SalesOrganization = '3000'

group by

  so.SalesDocument,
  so.SalesDocumentItem,
  uom.QuantityDenominator,
  so.Product,
  so.YY1_Color1_SDI,
  so.YY1_Size1_SDI,
  so.Plant,
  so.OrderQuantity,
  so.OrderQuantityUnit,
  so.SoldToParty,
  so.CreationDate,
  sh.SalesOrganization,

  bp.BusinessPartnerFullName,

  ds.DeliveryDocument,
  saved.DeliveryDocumentItem,

  saved.ActualDeliveryQuantity,

  uom.QuantityNumerator,

  dh.OverallPickingStatus,
  dh.OverallGoodsMovementStatus
