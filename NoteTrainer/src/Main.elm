port module Main exposing (..)

import Browser exposing (element)
import Filter exposing (Filter(..), OutputType(..), generator)
import Html exposing (Html, a, audio, button, div, h1, h4, input, label, li, option, p, select, source, span, text, ul)
import Html.Attributes as A exposing (attribute, autoplay, checked, class, controls, href, id, max, min, name, selected, src, step, style, type_, value)
import Html.Events exposing (onCheck, onClick, onInput)
import Html.Events.Extra exposing (onChange)
import Json.Encode as E exposing (Value, float, int, list, object)
import List as L exposing (head, map)
import Maybe as M exposing (map, withDefault)
import Music exposing (Music(..), a440, allNotes, chordToString, mkNote, musicToNotes)
import Random exposing (generate)
import String exposing (append, contains, fromChar, fromInt, replace, toInt)
import Time exposing (every)
import Tuple exposing (first, second)
import Wave exposing (Wave(..), toWave, waveToString)


port play : E.Value -> Cmd msg


toMusic : Model -> E.Value
toMusic { music, bpm, volume, oscillatorWave } =
    E.object
        [ ( "frequencies", E.list (\x -> E.float x.frequency) <| musicToNotes <| music )
        , ( "seconds", E.float (bpmToSec bpm) )
        , ( "volume", E.int volume )
        , ( "oscillatorwave", E.string (waveToString oscillatorWave) )
        ]


main =
    Browser.element
        { init = init
        , view = view
        , update = update
        , subscriptions = subscriptions
        }


bpmToMillis : Int -> Float
bpmToMillis bpm =
    toFloat 60000 / toFloat bpm


bpmToSec : Int -> Float
bpmToSec bpm =
    toFloat 60 / toFloat bpm



-- Init -------------------------------------------------------------------


type alias Model =
    { bpm : Int
    , volume : Int
    , isPlaying : Bool
    , music : Music
    , outputType : OutputType
    , oscillatorWave : Wave
    , filter : Filter
    }


init : () -> ( Model, Cmd msg )
init _ =
    ( { bpm = 50, volume = 20, isPlaying = False, music = Melody a440, outputType = SingleNote, oscillatorWave = Sine, filter = ChromaticScale }, Cmd.none )



-- Update -----------------------------------------------------------------


type Msg
    = BpmChanged Int
    | VolumeChanged Int
    | WaveChanged String
    | FilterChange Filter
    | OutputChange OutputType
    | Start
    | NewMusic Music
    | ChangeNote
    | Stop


update : Msg -> Model -> ( Model, Cmd Msg )
update msg model =
    case msg of
        BpmChanged bpm ->
            ( { model | bpm = bpm }, Cmd.none )

        VolumeChanged volume ->
            ( { model | volume = volume }, Cmd.none )

        WaveChanged wave ->
            ( { model | oscillatorWave = withDefault Sine (toWave wave) }, Cmd.none )

        FilterChange filter ->
            ( { model | filter = filter }, Cmd.none )

        OutputChange outputType ->
            ( { model | outputType = outputType }, Cmd.none )

        Start ->
            ( { model | isPlaying = True }, Cmd.none )

        Stop ->
            ( { model | isPlaying = False }, Cmd.none )

        ChangeNote ->
            ( model, generate NewMusic (generator model.filter model.outputType) )

        NewMusic m ->
            let
                newModel =
                    { model | music = m }
            in
            ( newModel, play (toMusic newModel) )



-- Subscriptions ----------------------------------------------------------


subscriptions : Model -> Sub Msg
subscriptions model =
    case model.isPlaying of
        True ->
            every (bpmToMillis model.bpm) (\_ -> ChangeNote)

        False ->
            Sub.none



-- View -------------------------------------------------------------------


view : Model -> Html Msg
view model =
    div [ id "sliderContainer", style "width" "100%" ]
        [ noteTrainerControls model
        , slider model.bpm
        , optionPanel model
        , viewMusic model.music
        ]


noteTrainerControls : Model -> Html Msg
noteTrainerControls model =
    div [ class "mb-3" ]
        [ div
            [ class "gap-3"
            , style "display" "flex"
            , style "flex-direction" "row"
            , style "justify-content" "center"
            , style "align-items" "center"
            ]
            [ div [ style "margin-right" ".5em" ] [ p [ id "bpmSliderValue", style "font-size" "large", style "margin" "auto" ] [ text ("BPM: " ++ fromInt model.bpm) ] ]
            , div [ style "margin-right" ".5em", style "margin-left" ".5em" ] [ startButton model.isPlaying ]
            , div [ class "d-flex flex-column align-items-center", style "text-align" "center", style "margin-left" ".5em" ]
                [ p [ class "mb-1", style "margin-bottom" "0px" ] [ text "🔉" ]
                , input
                    [ type_ "range"
                    , A.min "0"
                    , A.max "100"
                    , value (fromInt model.volume)
                    , id "volumeSlider"
                    , style "width" "100px"
                    , style "margin-left" "auto"
                    , style "margin-right" "auto"
                    , onInput (toInt >> withDefault 60 >> VolumeChanged)
                    ]
                    []
                ]
            ]
        ]


startButton : Bool -> Html Msg
startButton isPlaying =
    let
        ( msg, btnClass, btnText ) =
            case isPlaying of
                True ->
                    ( Stop, "btn-danger", "Stop" )

                False ->
                    ( Start, "btn-success", "Start" )
    in
    button
        [ style "min-width" "80px"
        , style "margin" "auto"
        , style "margin-bottom" "1em"
        , style "margin-top" "1em"
        , class "btn btn-lg px-4 shadow-sm"
        , class btnClass
        , onClick msg
        ]
        [ text btnText ]


slider : Int -> Html Msg
slider bpm =
    div [ class "mb-4 px-3", style "max-width" "500px", style "margin" "0 auto 1em auto", style "padding" "0 1em" ]
        [ input
            [ type_ "range"
            , A.min "20"
            , A.max "220"
            , value (fromInt bpm)
            , id "bpmSlider"
            , step "5"
            , class "form-range"
            , onInput (toInt >> withDefault 60 >> BpmChanged)
            ]
            []
        ]


viewMusic : Music -> Html Msg
viewMusic music =
    case music of
        Melody n ->
            div
                [ class "my-4 text-center"
                , style "min-width" "300px"
                , style "text-align" "center"
                ]
                [ p [ class "m-0", style "font-size" "10em", style "margin" "0", style "line-height" "1.1" ] [ text n.name ]
                ]

        Harmony h ->
            let
                chordString =
                    chordToString h
            in
            div
                [ class "my-4 gap-3"
                , style "min-width" "300px"
                , style "display" "flex"
                , style "flex-direction" "row"
                , style "justify-content" "center"
                , style "align-items" "center"
                ]
                [ p [ style "font-size" "9em" ] [ text (first chordString) ]
                , p [ style "font-size" "3em" ] [ text (second chordString) ]
                ]


optionPanel : Model -> Html Msg
optionPanel model =
    div [ class "card bg-dark text-light border-secondary mx-auto my-4 shadow", style "max-width" "500px" ]
        [ button
            [ class "btn btn-outline-secondary w-100 py-3 rounded-bottom-0 fs-5"
            , type_ "button"
            , attribute "data-bs-toggle" "collapse"
            , attribute "data-bs-target" "#collapseOptions"
            , attribute "aria-expanded" "false"
            , attribute "aria-controls" "collapseOptions"
            ]
            [ text "Note Trainer Options" ]
        , div [ id "collapseOptions", class "collapse" ]
            [ panelBody model ]
        ]


panelBody : Model -> Html Msg
panelBody model =
    let
        ( chromaticScaleClass, tonalityClass, tonalityKey ) =
            case model.filter of
                ChromaticScale ->
                    ( "btn-primary", "btn-outline-primary", Nothing )

                ByNoteTonality n ->
                    ( "btn-outline-primary", "btn-primary", Just n.name )

        radio msg isChecked labelText =
            div [ class "form-check form-check-inline mx-3" ]
                [ input [ class "form-check-input", name "outputRadio", type_ "radio", onCheck (\_ -> msg), checked isChecked ] []
                , label [ class "form-check-label" ] [ text labelText ]
                ]
    in
    div [ class "card-body p-4 d-flex flex-column align-items-center gap-4" ]
        [ div [ class "d-flex align-items-center gap-2" ]
            [ label [ class "form-label mb-0", A.for "waveForm" ] [ text "Waveform" ]
            , select
                [ id "waveForm"
                , class "form-select w-auto"
                , onChange WaveChanged
                ]
                [ option [ selected True, value "sine" ] [ text "Sine" ]
                , option [ value "triangle" ] [ text "Triangle" ]
                , option [ value "square" ] [ text "Square" ]
                , option [ value "sawtooth" ] [ text "Sawtooth" ]
                ]
            ]
        , div [ class "btn-group my-2" ]
            [ button
                [ class "btn"
                , class chromaticScaleClass
                , type_ "button"
                , onClick (FilterChange ChromaticScale)
                ]
                [ text "Chromatic Scale" ]
            , tonalityButtonGroup tonalityClass tonalityKey
            ]
        , div []
            [ radio (OutputChange Triad) (model.outputType == Triad) "Triads"
            , radio (OutputChange Tetrad) (model.outputType == Tetrad) "Tetrad"
            , radio (OutputChange SingleNote) (model.outputType == SingleNote) "Note"
            ]
        ]


tonalityButtonGroup : String -> Maybe String -> Html Msg
tonalityButtonGroup tonalityClass tonalityKey =
    let
        menuElements =
            L.map
                (\n ->
                    let
                        activeClass =
                            if (M.map ((==) n.name) >> withDefault False) tonalityKey then
                                " active"

                            else
                                ""
                    in
                    li []
                        [ button
                            [ type_ "button"
                            , class ("dropdown-item" ++ activeClass)
                            , onClick (FilterChange (ByNoteTonality n))
                            ]
                            [ text n.name ]
                        ]
                )
                allNotes
    in
    div [ class "btn-group" ]
        [ button
            [ id "byTonalityDropdown"
            , class "btn dropdown-toggle"
            , class tonalityClass
            , type_ "button"
            , attribute "data-bs-toggle" "dropdown"
            , attribute "aria-expanded" "false"
            ]
            [ text ((M.map (append "Tonality ") >> withDefault "By Tonality") tonalityKey) ]
        , ul [ class "dropdown-menu dropdown-menu-dark", style "max-height" "250px", style "overflow-y" "auto" ] menuElements
        ]
