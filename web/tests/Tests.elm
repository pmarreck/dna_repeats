module Tests exposing (suite)

import Expect
import Explorer exposing (Selection(..))
import Json.Decode as Decode
import Test exposing (Test, describe, test)


suite : Test
suite =
    describe "Illustration only"
        [ test "accept only positions in the loaded map" <|
            \_ ->
                List.map (Explorer.readOffset 65536) [ "0", "3917", "65535", "65536", "-1", "3.5", "", "1e3" ]
                    |> Expect.equal [ Just 0, Just 3917, Just 65535, Nothing, Nothing, Nothing, Nothing, Nothing ]
        , test "history resolves the old illustration separately" <|
            \_ ->
                List.map (Explorer.route 14) [ "#hit-3", "#copy-14", "#map", "#copy-0", "#copy-15", "#hit-4", "#benchmark" ]
                    |> Expect.equal [ Small 3, Copy 14, Overview, Invalid, Invalid, Invalid, Overview ]
        , test "changing the location clears hidden highlights and edits" <|
            \_ ->
                Explorer.start 14 "#copy-2"
                    |> Explorer.change Explorer.Toggle
                    |> Explorer.change (Explorer.TypeOffset "65536")
                    |> Explorer.change (Explorer.Navigate "#copy-6")
                    |> Expect.equal (Explorer.start 14 "#copy-6")
        , test "missing and malformed data fail closed" <|
            \_ ->
                [ "null", "{}", "{\"corpus\":null}", "{\"starts\":[0,\"one\"]}" ]
                    |> List.map (Decode.decodeString Explorer.decoder)
                    |> List.map Result.toMaybe
                    |> Expect.equal [ Nothing, Nothing, Nothing, Nothing ]
        , test "a copy crossing a row keeps both pieces" <|
            \_ -> Explorer.segments 12798 24 |> Expect.equal [ ( 510, 24, 2 ), ( 0, 25, 22 ) ]
        , test "a copy ending on the boundary has no empty piece" <|
            \_ -> Explorer.segments 488 24 |> Expect.equal [ ( 488, 0, 24 ) ]
        ]
