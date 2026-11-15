# rustup: the toolchains live per user under ~/.rustup, the tools in ~/.cargo/bin.
if [ -d "$HOME/.cargo/bin" ]; then
	case ":$PATH:" in
		*":$HOME/.cargo/bin:"*) ;;
		*) PATH="$HOME/.cargo/bin:$PATH" ;;
	esac
fi
