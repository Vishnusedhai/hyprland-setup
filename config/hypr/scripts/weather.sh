#!/usr/bin/env bash
# weather.sh [--force]   Weather for WEATHER_CITY (settings.env) from Open-Meteo (free, no key).
# Writes ~/.cache/hyprisland/weather.json for the island; keeps the last good copy when offline.
# WEATHER_UNITS=metric|imperial.  Refreshes at most every 30 minutes unless --force.
source "$(dirname "$0")/common.sh"
OUT="$CACHE/weather.json"
GEO="$CACHE/weather-geo.json"
CURL=(curl -fsS --max-time 12 --retry 1)
city="${WEATHER_CITY:-}"
units="${WEATHER_UNITS:-metric}"

[[ -n "$city" ]] || { jq -cn '{error:"no-city"}' > "$OUT"; cat "$OUT"; exit 0; }

if [[ "${1:-}" != --force && -s "$OUT" ]] && jq -e --arg c "$city" --arg u "$units" \
     '.city_query == $c and .units == $u and (now - .fetchedAt) < 1800' "$OUT" >/dev/null 2>&1; then
    cat "$OUT"; exit 0
fi

stale() { # keep the old data, flag it
    if [[ -s "$OUT" ]] && jq -e '.current' "$OUT" >/dev/null 2>&1; then
        jq -c --arg e "$1" '. + {stale:true, error:$e}' "$OUT" > "$OUT.tmp" && mv -f "$OUT.tmp" "$OUT"
    else
        jq -cn --arg e "$1" --arg c "$city" '{error:$e, city_query:$c}' > "$OUT"
    fi
    cat "$OUT"; exit 0
}

# 1. city → coordinates (cached per city)
if ! jq -e --arg c "$city" '.query == $c and .lat' "$GEO" >/dev/null 2>&1; then
    q=$(jq -rn --arg c "${city%%,*}" '$c|@uri')
    g=$("${CURL[@]}" "https://geocoding-api.open-meteo.com/v1/search?name=$q&count=5&language=en&format=json") || stale offline
    # "Pokhara, Nepal" → prefer the result in that country
    want=$(sed -n 's/^[^,]*,[[:space:]]*//p' <<<"$city")
    jq -ce --arg c "$city" --arg w "$want" '
        (.results // []) as $r
        | ([$r[] | select($w != "" and ((.country // "" | ascii_downcase) == ($w|ascii_downcase) or (.admin1 // "" | ascii_downcase) == ($w|ascii_downcase) or (.country_code // "" | ascii_downcase) == ($w|ascii_downcase)))][0] // $r[0])
        | select(. != null)
        | {query:$c, name:.name, country:(.country // ""), lat:.latitude, lon:.longitude, tz:(.timezone // "auto")}' <<<"$g" > "$GEO.tmp" \
        && mv -f "$GEO.tmp" "$GEO" || { rm -f "$GEO.tmp"; jq -cn --arg c "$city" '{error:"not-found", city_query:$c}' > "$OUT"; cat "$OUT"; exit 0; }
fi
lat=$(jq -r .lat "$GEO"); lon=$(jq -r .lon "$GEO")

# 2. forecast
extra=""
[[ $units == imperial ]] && extra="&temperature_unit=fahrenheit&wind_speed_unit=mph"
f=$("${CURL[@]}" "https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lon&current=temperature_2m,apparent_temperature,relative_humidity_2m,is_day,weather_code,wind_speed_10m&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,precipitation_probability_max&timezone=auto&forecast_days=5$extra") || stale offline

jq -c --slurpfile geo "$GEO" --arg c "$city" --arg u "$units" '
    {
      city_query: $c, units: $u, fetchedAt: now, stale: false,
      city: $geo[0].name, country: $geo[0].country, lat: $geo[0].lat, lon: $geo[0].lon,
      tempUnit: (if $u == "imperial" then "°F" else "°C" end),
      windUnit: (if $u == "imperial" then "mph" else "km/h" end),
      current: {
        temp: .current.temperature_2m, feels: .current.apparent_temperature,
        humidity: .current.relative_humidity_2m, wind: .current.wind_speed_10m,
        code: .current.weather_code, isDay: (.current.is_day == 1)
      },
      daily: [range(0; (.daily.time | length)) as $i | {
        date: .daily.time[$i], code: .daily.weather_code[$i],
        max: .daily.temperature_2m_max[$i], min: .daily.temperature_2m_min[$i],
        rain: (.daily.precipitation_probability_max[$i] // 0),
        sunrise: .daily.sunrise[$i], sunset: .daily.sunset[$i]
      }]
    }' <<<"$f" > "$OUT.tmp" && mv -f "$OUT.tmp" "$OUT" || stale bad-data
cat "$OUT"
