module Explorer exposing (Action(..), Example, Model, Selection(..), change, decoder, readOffset, route, segments, start)

import Json.Decode as Decode exposing (Decoder)


type alias Example =
    { unit : String
    , starts : List Int
    , corpus : String
    , picture : String
    , graphic : String
    , hash : String
    }


decoder : Decoder Example
decoder =
    Decode.map6 Example
        (Decode.field "unit" Decode.string)
        (Decode.field "starts" (Decode.list Decode.int))
        (Decode.field "corpus" Decode.string)
        (Decode.field "picture" Decode.string)
        (Decode.field "graphic" Decode.string)
        (Decode.field "hash" Decode.string)
        |> Decode.andThen validate


validate : Example -> Decoder Example
validate sample =
    let
        size : Int
        size =
            String.length sample.unit

        count : Int
        count =
            List.length sample.starts

        minimumStarts : List Int
        minimumStarts =
            32 :: List.map (\offset -> offset + size + 128) sample.starts

        fits : Int -> Int -> Bool
        fits lower offset =
            offset
                >= lower
                && offset
                + size
                <= 65504
                && String.slice offset (offset + size) sample.corpus
                == sample.unit
    in
    if
        size
            >= 12
            && size
            <= 24
            && count
            >= 9
            && count
            <= 16
            && String.length sample.corpus
            == 65536
            && String.all (\ch -> List.member ch [ 'A', 'C', 'G', 'T' ]) sample.corpus
            && String.startsWith "data:image/png;base64," sample.picture
            && String.startsWith "<svg" sample.graphic
            && List.all identity (List.map2 fits minimumStarts sample.starts)
    then
        Decode.succeed sample

    else
        Decode.fail "The illustration does not match the published example."


type Selection
    = Overview
    | Small Int
    | Copy Int
    | Offset String
    | Invalid


type alias Model =
    { count : Int, selection : Selection, visible : Bool }


type Action
    = Navigate String
    | TypeOffset String
    | Toggle


start : Int -> String -> Model
start count fragment =
    { count = count, selection = route count fragment, visible = True }


change : Action -> Model -> Model
change action model =
    case action of
        Navigate fragment ->
            start model.count fragment

        TypeOffset "" ->
            { model | selection = Overview }

        TypeOffset value ->
            { model | selection = Offset value, visible = True }

        Toggle ->
            { model | visible = not model.visible }


readOffset : Int -> String -> Maybe Int
readOffset limit raw =
    case String.toInt raw of
        Just index ->
            if index >= 0 && index < limit && String.all Char.isDigit raw then
                Just index

            else
                Nothing

        Nothing ->
            Nothing


route : Int -> String -> Selection
route count fragment =
    let
        select : Int -> Int -> (Int -> Selection) -> Selection
        select skip limit constructor =
            case readOffset (limit + 1) (String.dropLeft skip fragment) of
                Just index ->
                    if index > 0 then
                        constructor index

                    else
                        Invalid

                Nothing ->
                    Invalid
    in
    if String.startsWith "#copy-" fragment then
        select 6 count Copy

    else if String.startsWith "#hit-" fragment then
        select 5 3 Small

    else
        Overview


segments : Int -> Int -> List ( Int, Int, Int )
segments offset size =
    let
        x : Int
        x =
            modBy 512 offset

        row : Int
        row =
            offset // 512

        first : Int
        first =
            min size (512 - x)
    in
    if first == size then
        [ ( x, row, size ) ]

    else
        [ ( x, row, first ), ( 0, row + 1, size - first ) ]
