#!/usr/bin/env bash

set -e              # exit the script at the instant an error occurs

ALLOWED=("ged" "kimitachi" "aya" "red-turtle" "marnie" "kaguyahime" "kazetachinu" "kokurikozaka" "karigurashi" "ponyo" "ged" "howl" "baron" "ghiblies" "chihiro" "yamada" "mononoke" "mimi" "onyourmark" "tanuki" "umi" "porco" "omoide" "majo" "totoro" "hotarunohaka" "laputa" "nausicaa")

# functions cannot return values so I am setting global variables here
MOVIE=""
OUTDIR=""
URL=""
HTML=""
LINKS=()

# main function here
main() {
    # if number of arguments is less than 1, tell the user to pass atleast the movie code
    if [[ "${#@}" -lt "1" ]]; then
        echo "You passed arguments 0 arguments."
        echo "Atleast pass the movie code."
        exit 2
    fi

    MOVIE="$1"
    OUTDIR="$2"
    URL="https://www.ghibli.jp/works/${MOVIE}/"

    # now we can call the functions in sequence
    set_html 
    set_links
    download_images
    
    # successfully exit
    exit 0
}

set_html() { 
    HTML=$(curl -A "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/132.0.6789.58 Safari/537.36" \
        --fail      \
        --silent    \
        --location  \
        "${URL}")

    # if the site responded with 404, $? will be 22 (not 0 basically). In that case, we exit
    if [[ $? -ne 0 ]]; then
        echo "Script Terminating..."
        echo "Please check if your the movie code you provided is correct."
        echo "And confirm that you are connected to the Internet."
        exit 1
    fi
    # HTML variable now contains the html source of the site.
    return 0
}

set_links() {
    # assuming no errors occur here
    mapfile -t LINKS < <(echo "${HTML}" | grep -o "https://www.ghibli.jp/gallery/${MOVIE}[^\"]*")
    return 0;
}

download_images() {
    # if the LINKS array is somehow empty
    if [[ "${#LINKS[@]}" -lt 1 ]]; then
        echo "Somehow, we couldn't fetch any links to images."
        echo "Contact the author"
        exit 3
    fi

    # Didn't want to add an extra dependency by using wget so we're using a slower alternative using curl and a for
    # loop 
    for l in "${LINKS[@]}"; do
        curl -O -J --silent --create-dirs --output-dir "${OUTDIR}" "${l}"
        echo "Successfully downloaded: ${l}"
    done
}

# calling main here
main "$@"
