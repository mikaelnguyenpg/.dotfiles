HOSTNAME := $(shell hostname)

detect:
	@uname | grep -q Darwin && make macos || true
	@[ -f /etc/nixos/configuration.nix ] && make nixos || true
	@uname | grep -q Linux && make ubuntu || true

ubuntu:
	nix run nixpkgs#home-manager -- switch --flake .#michael@$(HOSTNAME)
	bash scripts/ubuntu-extras.sh   # apt + flatpak ngoài Nix

macos:
	nix run nix-darwin -- switch --flake .#macos
	bash scripts/macos-extras.sh    # utm, extras

nixos:
	sudo nixos-rebuild switch --flake .#nixos --impure

update:
	# nix flake update && make detect
	# Cập nhật mọi input TRỪ nixpkgs-ollama (CUDA phải tự compile, rất lâu)
	sudo nix flake update $$(nix flake metadata --json 2>/dev/null \
	  | jq -r '.locks.nodes.root.inputs | keys[] | select(. != "nixpkgs-ollama")')

update-ollama:   # cập nhật riêng ollama (sẽ compile CUDA nếu chưa có cache)
	sudo nix flake update nixpkgs-ollama

# Bảo trì — xem docs/maintenance.md
health:   # báo cáo dung lượng & rác, chỉ đọc
	@bash scripts/health.sh

clean:    # dọn phần an toàn; ARGS=-n để xem trước, ARGS=-y để khỏi hỏi
	@bash scripts/clean.sh $(ARGS)

.PHONY: detect ubuntu macos nixos update update-ollama health clean
