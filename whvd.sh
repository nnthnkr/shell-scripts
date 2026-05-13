#!/usr/bin/env bash
#NOTE: above is apparently a security threat

DEPENDENCIES=(jq curl)

# variables to store api parameters (get parameters)
declare -A api_config=(
	[apikey]=""
	[q]=""
	[categories]="111"
	[purity]="100"
	[sorting]="date_added"
	[order]="desc"				
	[topRange]="1M"
	[atleast]=""
	[resolutions]=""
	[ratios]=""
	[color]=""
	[page]=""
	[seed]=""
)

# header data
API_URL='https://wallhaven.cc/api/v1/search'
USER_AGENT='Mozilla/5.0 (X11; Linux x86_64; rv:150.0) Gecko/20100101 Firefox/150.0'

check_dependencies() {
	for d in "${DEPENDENCIES[@]}"; do
		# https://stackoverflow.com/a/677212
		if ! command -v "$d" >/dev/null 2>&1; then
			printf "Make sure all dependencies are available.\n" 
			printf "Dependencies: ${DEPENDENCIES[@]}\n"
			exit 1
		fi
	done
}

display_help() {
	printf -- "%s\n"							\
	"Usage: $0 -q  <terms> [options]"			\
	""											\
	"Options:"									\
	"	-a		API key"						\
	"	-q		Search terms (mandatory)"		\
	"	-c		Categories (default is 111)"	\
	"				Available categories are:"					\
	"				general, anime, and people (in order)."		\
	"				1 to activate and 0 to deactivate."			\
	"	-p		Purity (default is 100)."						\
	"				Available purities are:"					\
	"				sfw, sketchy, and nsfw (requires API key)"	\
	"	-s		Sorting"						\
	"				Available: date_added*, relevance, random, views, favorites, toplist"	\
	"	-o			Order (desc* or asc)"			\
	"	-t		Top range."						\
	"				Available: 1d, 3d, 1w, 1M*, 3M, 6M, 1y"		\
	"	-u		Minimum resolution"				\
	"	-w		Resolutions (exact)"			\
	"	-y		Ratios (eg. 16:9)"				\
	"	-e		Colors (in hex)"				\
	"	-g		Page number"					\
	"	-j		Seed"							\
	"	-h		this help text"					\
	"";
	exit 0
}

parse_cli_options() {
	args="$1"
	
	while getopts ":a:q:c:p:s:ot:u:w:y:e:g:j:h" opt; do
		case "$opt" in
			a) api_config[apikey]="$OPTARG"			;;
			q) api_config[q]="$OPTARG"				;;
			c) api_config[categories]="$OPTARG"		;;
			p) api_config[purity]="$OPTARG"			;;
			s) api_config[sorting]="$OPTARG"		;;
			o) api_config[order]="asc"				;;
			t) api_config[topRange]="$OPTARG"		;;
			u) api_config[atleast]="$OPTARG"		;;
			w) api_config[resolutions]="$OPTARG"	;;
			y) api_config[ratios]="$OPTARG"			;;
			e) api_config[colors]="$OPTARG"			;;
			g) api_config[page]="$OPTARG"			;;
			j) api_config[seed]="$OPTARG"			;;
			h) display_help							;;
			:) 
				printf -- "-%s requires an argument\n" "$OPTARG"
				exit 1					;;
				
			\?) 
				printf -- "Invalid option -%s\n" "$OPTARG"	
				exit 1					;;
		esac
	done <<< "$args"
}

build_curl_arglist() {
	cmd=""
	for param in "${!api_config[@]}"; do
		[[ ! -z "${api_config[$param]}" ]] && cmd+="--data-urlencode \"$param=${api_config[$param]}\" ";
	done
	printf "%s" "$cmd"
}


main() {
	# check dependencies
	check_dependencies
	
	# set up config based on $1 (below line would exit in case of invalid arguments)
	parse_cli_options "$@"
	
	# we cannot continue if there are no search queries
	if [[ -z "${api_config[q]}" ]]; then
		printf "No search queries found. Provide at least one\n"
		printf "Exiting\n"
		exit 1
	fi

	cmd="curl -L -A \"${USER_AGENT}\" --get \"${API_URL}\" "
	cmd+=$(build_curl_arglist)
	
	current_page=1

	while (true); do
		resp=$(eval "$cmd --silent")
		num_of_images=$(jq '.meta.total' <<< "$resp")
		num_of_pages=$(jq '.meta.last_page' <<< "$resp")
	
		# if number of images is 0 then something is wrong. check command
		if [[ "$num_of_images" -eq "0" ]]; then
			printf "Zero images returned\n"
			printf "Please check your arguments and try again\n"
			exit 1
		fi
		
		# download images
		while read -r link; do
			akey="${api_config[apikey]}"
			curl -L -JO -A "${USER_AGENT}" -H "X-API-Key: ${akey}" "$link"
			sleep 1		# to avoid getting rate limited
		done <<< $(jq -r '.data.[].path' <<< "$resp")	
		((current_page += 1))
		
		if ((current_page > num_of_pages)); then
			break;
		fi	
	done
}

main "$@"
