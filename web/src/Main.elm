port module Main exposing (State, main)

import Browser
import Explorer exposing (Action(..), Example, Model, Selection(..))
import Html exposing (Html, a, aside, b, button, div, figcaption, figure, h2, img, input, label, mark, nav, p, span, text)
import Html.Attributes exposing (alt, attribute, class, classList, href, id, maxlength, placeholder, src, style, tabindex, title, type_, value)
import Html.Events exposing (onClick, onInput)
import Json.Decode as Decode
import Url


port fragmentChanged : (String -> msg) -> Sub msg


type State
    = Unavailable
    | Ready Example Model


main : Program Decode.Value State Action
main =
    Browser.element
        { init =
            \flags ->
                case Decode.decodeValue Explorer.decoder flags of
                    Ok sample ->
                        ( Ready sample (Explorer.start (List.length sample.starts) sample.hash), Cmd.none )

                    Err _ ->
                        ( Unavailable, Cmd.none )
        , update =
            \action state ->
                case state of
                    Unavailable ->
                        ( Unavailable, Cmd.none )

                    Ready sample model ->
                        ( Ready sample (Explorer.change action model), Cmd.none )
        , subscriptions = \_ -> fragmentChanged Navigate
        , view = view
        }


view : State -> Html Action
view state =
    case state of
        Unavailable ->
            p [ attribute "role" "alert" ] [ text "Map data unavailable. The static example follows." ]

        Ready sample model ->
            div [ id "interactive" ]
                [ div [ class "workspace", id "map" ]
                    [ figure []
                        [ div [ class "row" ]
                            [ span [ class "tag" ] [ text "Full corpus" ]
                            , button
                                [ onClick Toggle
                                , attribute "aria-pressed"
                                    (if model.visible then
                                        "true"

                                     else
                                        "false"
                                    )
                                ]
                                [ text
                                    (if model.visible then
                                        "Hide highlights"

                                     else
                                        "Show highlights"
                                    )
                                ]
                            ]
                        , div [ class "chart" ]
                            (img [ src sample.picture, alt "The fictional string in 128 rows of 512 letters." ] []
                                :: markers sample model
                            )
                        , div [ class "legend" ]
                            (List.map (\base -> span [ class base ] [ text base ]) [ "A", "C", "G", "T", "Repeat" ])
                        , figcaption [] [ text "Read left to right, 512 letters per row. The first offset is zero. Highlights show the precomputed insertion positions." ]
                        ]
                    , aside []
                        [ div [ class "row" ]
                            [ h2 [] [ text "Inspect a copy" ]
                            , a [ href "#map", onClick (Navigate "#map") ] [ text "Reset" ]
                            ]
                        , nav [ class "copies", attribute "aria-label" "Choose a copy" ]
                            (List.indexedMap (choice model.selection) sample.starts)
                        , label [ class "offset" ]
                            [ text "Or jump to an offset"
                            , input
                                [ type_ "text"
                                , attribute "inputmode" "numeric"
                                , attribute "autocomplete" "off"
                                , maxlength 6
                                , placeholder "0–65535"
                                , onInput TypeOffset
                                , value
                                    (case model.selection of
                                        Offset raw ->
                                            raw

                                        _ ->
                                            ""
                                    )
                                ]
                                []
                            ]
                        , div [ attribute "aria-live" "polite", class "card" ] (closeUp sample model.selection)
                        ]
                    ]
                , smallExample sample model.selection
                ]


choice : Selection -> Int -> Int -> Html Action
choice selected index offset =
    let
        number : Int
        number =
            index + 1

        target : String
        target =
            "copy-" ++ String.fromInt number
    in
    a
        [ href ("#" ++ target)
        , id target
        , onClick (Navigate ("#" ++ target))
        , attribute "aria-label" ("Copy " ++ String.fromInt number ++ ", offset " ++ String.fromInt offset)
        , attribute "aria-current"
            (if selected == Copy number || (selected == Overview && number == 1) then
                "true"

             else
                "false"
            )
        ]
        [ text (String.padLeft 2 '0' (String.fromInt number)) ]


markers : Example -> Model -> List (Html Action)
markers sample model =
    if model.visible then
        let
            copy : Int -> Int -> List (Html Action)
            copy index offset =
                Explorer.segments offset (String.length sample.unit)
                    |> List.map (pin ("#copy-" ++ String.fromInt (index + 1)) (model.selection == Copy (index + 1) || (model.selection == Overview && index == 0)))

            cursor : List (Html Action)
            cursor =
                case model.selection of
                    Offset raw ->
                        case Explorer.readOffset 65536 raw of
                            Just offset ->
                                List.map (pin "" True) (Explorer.segments offset 1)

                            Nothing ->
                                []

                    _ ->
                        []
        in
        List.concat (List.indexedMap copy sample.starts) ++ cursor

    else
        []


pin : String -> Bool -> ( Int, Int, Int ) -> Html Action
pin target active ( x, y, width ) =
    let
        percent : Int -> Float -> String
        percent amount total =
            String.fromFloat (100 * toFloat amount / total) ++ "%"

        placement : List (Html.Attribute Action)
        placement =
            [ classList [ ( "pin", True ), ( "active", active ) ]
            , style "left" (percent x 512)
            , style "top" (percent y 128)
            , style "width" (percent width 512)
            , attribute "aria-hidden" "true"
            ]
    in
    if String.isEmpty target then
        span placement []

    else
        a (href target :: tabindex -1 :: title (String.dropLeft 1 target) :: onClick (Navigate target) :: placement) []


closeUp : Example -> Selection -> List (Html Action)
closeUp sample selection =
    case selection of
        Invalid ->
            [ p [ attribute "role" "alert" ] [ text "Unknown copy. Choose a numbered position or reset." ] ]

        Offset raw ->
            case Explorer.readOffset 65536 raw of
                Nothing ->
                    [ p [ attribute "role" "alert" ] [ text "Enter a whole number from 0 to 65535." ] ]

                Just offset ->
                    [ b [] [ text ("Offset " ++ String.fromInt offset) ]
                    , window sample.corpus offset 1 14
                    , p [ class "gap" ] [ text "The highlighted letter is at the requested position." ]
                    ]

        Copy number ->
            copyView sample number

        Small _ ->
            copyView sample 1

        Overview ->
            copyView sample 1


window : String -> Int -> Int -> Int -> Html Action
window corpus offset size flank =
    div [ class "zoom" ]
        [ text (String.slice (max 0 (offset - flank)) offset corpus)
        , mark [] [ text (String.slice offset (offset + size) corpus) ]
        , text (String.slice (offset + size) (offset + size + flank) corpus)
        ]


copyView : Example -> Int -> List (Html Action)
copyView sample number =
    let
        size : Int
        size =
            String.length sample.unit

        offset : Int
        offset =
            List.drop (number - 1) sample.starts |> List.head |> Maybe.withDefault 0

        gap : String
        gap =
            if number == 1 then
                String.fromInt offset ++ " letters before the first copy"

            else
                case List.head (List.drop (number - 2) sample.starts) of
                    Just previous ->
                        String.fromInt (offset - previous - size) ++ " letters since the previous copy"

                    Nothing ->
                        ""
    in
    [ div [ class "row" ]
        [ b [] [ text ("Copy " ++ String.fromInt number) ]
        , span [] [ text (String.fromInt offset ++ " – " ++ String.fromInt (offset + size - 1)) ]
        ]
    , window sample.corpus offset size 4
    , p [ class "gap" ] [ text gap ]
    , if modBy 512 offset + size > 512 then
        p [ class "wrap" ] [ text "This copy continues on the next row of the map." ]

      else
        text ""
    ]


smallExample : Example -> Selection -> Html Action
smallExample sample selected =
    let
        tone : Int -> String -> String
        tone number svg =
            case selected of
                Small current ->
                    if number == current then
                        svg

                    else
                        let
                            target : String
                            target =
                                "id=\"unit-" ++ String.fromInt number ++ "\""
                        in
                        String.replace target (target ++ " fill=\"#a9c2ca\"") svg

                _ ->
                    svg

        illustration : String
        illustration =
            List.foldl tone sample.graphic [ 1, 2, 3 ]

        link : Int -> String -> Html Action
        link index labelText =
            let
                target : String
                target =
                    "hit-" ++ String.fromInt (index + 1)
            in
            a
                [ class "choice"
                , href ("#" ++ target)
                , id target
                , onClick (Navigate ("#" ++ target))
                , attribute "aria-current"
                    (if selected == Small (index + 1) then
                        "true"

                     else
                        "false"
                    )
                ]
                [ text labelText ]
    in
    div [ class "mini" ]
        [ img [ src ("data:image/svg+xml," ++ Url.percentEncode illustration), alt "Three GTA copies separated by two and four letters." ] []
        , div []
            [ div [ class "row" ] [ h2 [] [ text "A closer look at gaps" ], a [ href "#map" ] [ text "Reset" ] ]
            , nav [ attribute "aria-label" "Short example" ]
                (List.indexedMap link [ "First 0–2", "Second 5–7", "Third 12–14" ])
            ]
        ]
