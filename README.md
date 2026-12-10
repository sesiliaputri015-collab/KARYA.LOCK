# KARYA.LOCK — Arsip Hak Cipta & Lisensi Karya Kreatif

Aplikasi Terdesentralisasi (DApp) untuk pencatatan bukti waktu penciptaan karya kreatif (*timestamped proof-of-creation* berbasis ERC-721 & IPFS) sekaligus distribusi lisensi *Personal* dan *Commercial* dengan pembagian royalti otomatis (97.5% kreator, 2.5% fee protokol) di jaringan **Ethereum Sepolia Testnet**.

## Identitas Pengembang
- **Nama / NIM:** Sesilia Putri Maryanto / 6724600009
- **Program Studi:** S1 Sistem Informasi — Universitas Pancasakti Tegal
- **Mata Kuliah:** Blockchain (UAS)

## Arsitektur Teknis
- **Smart Contract Layer:** Solidity `^0.8.20` dengan OpenZeppelin (`ERC721`, `Ownable`), custom errors, `struct`, `mapping`, `events`, serta mitigasi Reentrancy menggunakan pola *Checks-Effects-Interactions* dan `nonReentrant` guard.
- **Decentralized Storage Layer:** Pinata IPFS API (`pinFileToIPFS` & `pinJSONToIPFS`) untuk menyimpan berkas karya dan metadata sertifikat ERC-721 secara permanen, sementara *CID* dan *URI* dicatat *on-chain*.
- **Frontend & Web3 Layer:** HTML5/CSS3/JavaScript dengan **Ethers.js v6** dan autentikasi **MetaMask** (`window.ethereum`).

## Informasi Deployment (Sepolia Testnet)
- **Kontrak:** `KaryaLockRegistry` (Simbol token: `KLOCK`)
- **Contract Address:** `0xf02EcEaA58C44fA658365A0BF84167744E54B07F`
- **Deploy Tx Hash:** `0xf972d2fceb96757e680ee199be1a9a273fc9ccffb027434e46139b3343981361` (Blok `12302326`)
- **Sepolia Etherscan:** https://sepolia.etherscan.io/address/0xf02EcEaA58C44fA658365A0BF84167744E54B07F

## Struktur Repository
- `contracts/KaryaLockRegistry.sol` — Smart contract Solidity
- `frontend/index.html` — Antarmuka web DApp
- `screenshots/` — Bukti tangkapan layar pengujian dan implementasi
- `docs/` — Laporan akhir / whitepaper proyek UAS

## Cara Menjalankan Lokal
1. Buka `contracts/KaryaLockRegistry.sol` di **Remix IDE** (Compiler `0.8.20+`).
2. Deploy ke **Ethereum Sepolia Testnet** melalui Injected Provider (MetaMask) dan lakukan verifikasi kode sumber di **Sepolia Etherscan** *(atau langsung gunakan alamat kontrak yang sudah ter-deploy di atas)*.
3. Jalankan `frontend/index.html` melalui Live Server (VS Code) atau hosting statis (Vercel/Netlify).
4. Masukkan **Contract Address Sepolia** dan **Pinata JWT** milikmu sendiri, lalu hubungkan MetaMask di jaringan Sepolia.

> **Catatan Keamanan:** Jangan menuliskan *Pinata JWT* atau *private key* di dalam file *repository* publik.
