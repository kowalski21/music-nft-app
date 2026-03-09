#[test_only]
module music_nft::music_nft_tests;

use music_nft::music_token::{Self, MusicNFT, MintCap, MUSIC_TOKEN};
use sui::test_scenario::{Self as ts, Scenario};
use sui::test_utils;
use std::string;
use sui::url;

// Test constants
const ADMIN: address = @0xAD;
const USER1: address = @0xA1;
const USER2: address = @0xA2;

// Sample NFT data
const TEST_NAME: vector<u8> = b"Test Song";
const TEST_ARTIST: vector<u8> = b"Test Artist";
const TEST_ALBUM: vector<u8> = b"Test Album";
const TEST_GENRE: vector<u8> = b"Electronic";
const TEST_DURATION: u64 = 180; // 3 minutes
const TEST_RELEASE_YEAR: u64 = 2024;
const TEST_MUSIC_URL: vector<u8> = b"https://ipfs.io/ipfs/test123";
const TEST_COVER_ART_URL: vector<u8> = b"https://ipfs.io/ipfs/cover123";
const TEST_DESCRIPTION: vector<u8> = b"A test music NFT";
const TEST_TRACK_NUMBER: u8 = 1;
const TEST_ROYALTY_PERCENTAGE: u16 = 500; // 5%

// Helper function to get OTW for testing
fun get_otw_for_testing(): MUSIC_TOKEN {
    test_utils::create_one_time_witness<MUSIC_TOKEN>()
}

// Test initialization and basic functionality
#[test]
fun test_init_and_mint_cap() {
    let mut scenario = ts::begin(ADMIN);
    
    // Initialize the module
    {
        let otw = get_otw_for_testing();
        music_token::test_init(otw, scenario.ctx());
    };
    
    // Check that MintCap was created and transferred to admin
    scenario.next_tx(ADMIN);
    {
        let mint_cap = scenario.take_from_sender<MintCap>();
        let (max_supply, minted_count) = music_token::mint_cap_info(&mint_cap);
        
        assert!(max_supply == 10000, 0);
        assert!(minted_count == 0, 1);
        
        scenario.return_to_sender(mint_cap);
    };
    
    scenario.end();
}

// Test minting a music NFT
#[test]
fun test_mint_music_nft() {
    let mut scenario = ts::begin(ADMIN);
    
    // Initialize
    {
        let otw = get_otw_for_testing();
        music_token::test_init(otw, scenario.ctx());
    };
    
    // Mint NFT
    scenario.next_tx(ADMIN);
    {
        let mut mint_cap = scenario.take_from_sender<MintCap>();
        
        let _nft_id = music_token::mint_music_nft(
            &mut mint_cap,
            TEST_NAME,
            TEST_ARTIST,
            TEST_ALBUM,
            TEST_GENRE,
            TEST_DURATION,
            TEST_RELEASE_YEAR,
            TEST_MUSIC_URL,
            TEST_COVER_ART_URL,
            TEST_DESCRIPTION,
            TEST_TRACK_NUMBER,
            TEST_ROYALTY_PERCENTAGE,
            USER1,
            scenario.ctx()
        );
        
        // Check mint cap was updated
        let (max_supply, minted_count) = music_token::mint_cap_info(&mint_cap);
        assert!(max_supply == 10000, 2);
        assert!(minted_count == 1, 3);
        
        scenario.return_to_sender(mint_cap);
    };
    
    // Verify NFT was created and sent to USER1
    scenario.next_tx(USER1);
    {
        let nft = scenario.take_from_sender<MusicNFT>();
        
        // Test all view functions
        assert!(*music_token::name(&nft) == string::utf8(TEST_NAME), 4);
        assert!(*music_token::artist(&nft) == string::utf8(TEST_ARTIST), 5);
        assert!(*music_token::album(&nft) == string::utf8(TEST_ALBUM), 6);
        assert!(*music_token::genre(&nft) == string::utf8(TEST_GENRE), 7);
        assert!(music_token::duration(&nft) == TEST_DURATION, 8);
        assert!(music_token::release_year(&nft) == TEST_RELEASE_YEAR, 9);
        assert!(*music_token::music_url(&nft) == url::new_unsafe_from_bytes(TEST_MUSIC_URL), 10);
        assert!(*music_token::cover_art_url(&nft) == url::new_unsafe_from_bytes(TEST_COVER_ART_URL), 11);
        assert!(*music_token::description(&nft) == string::utf8(TEST_DESCRIPTION), 12);
        assert!(music_token::track_number(&nft) == TEST_TRACK_NUMBER, 13);
        assert!(music_token::royalty_percentage(&nft) == TEST_ROYALTY_PERCENTAGE, 14);
        assert!(music_token::creator(&nft) == ADMIN, 15);
        
        scenario.return_to_sender(nft);
    };
    
    scenario.end();
}

// Test mint_to_sender convenience function
#[test]
fun test_mint_to_sender() {
    let mut scenario = ts::begin(ADMIN);
    
    // Initialize
    {
        let otw = get_otw_for_testing();
        music_token::test_init(otw, scenario.ctx());
    };
    
    // Mint NFT to sender
    scenario.next_tx(ADMIN);
    {
        let mut mint_cap = scenario.take_from_sender<MintCap>();
        
        let nft_id = music_token::mint_to_sender(
            &mut mint_cap,
            TEST_NAME,
            TEST_ARTIST,
            TEST_ALBUM,
            TEST_GENRE,
            TEST_DURATION,
            TEST_RELEASE_YEAR,
            TEST_MUSIC_URL,
            TEST_COVER_ART_URL,
            TEST_DESCRIPTION,
            TEST_TRACK_NUMBER,
            TEST_ROYALTY_PERCENTAGE,
            scenario.ctx()
        );
        
        scenario.return_to_sender(mint_cap);
    };
    
    // Verify NFT was created and sent to ADMIN (sender)
    scenario.next_tx(ADMIN);
    {
        let nft = scenario.take_from_sender<MusicNFT>();
        assert!(*music_token::name(&nft) == string::utf8(TEST_NAME), 16);
        assert!(music_token::creator(&nft) == ADMIN, 17);
        scenario.return_to_sender(nft);
    };
    
    scenario.end();
}

// Test transfer functionality  
#[test]
fun test_transfer_music_nft() {
    let mut scenario = ts::begin(ADMIN);
    
    // Setup: Initialize and mint NFT  
    scenario.next_tx(ADMIN);
    {
        let otw = get_otw_for_testing();
        music_token::test_init(otw, scenario.ctx());
    };
    
    scenario.next_tx(ADMIN);
    {
        let mut mint_cap = scenario.take_from_sender<MintCap>();
        let _nft_id = music_token::mint_music_nft(
            &mut mint_cap,
            TEST_NAME,
            TEST_ARTIST,
            TEST_ALBUM,
            TEST_GENRE,
            TEST_DURATION,
            TEST_RELEASE_YEAR,
            TEST_MUSIC_URL,
            TEST_COVER_ART_URL,
            TEST_DESCRIPTION,
            TEST_TRACK_NUMBER,
            TEST_ROYALTY_PERCENTAGE,
            USER1,
            scenario.ctx()
        );
        scenario.return_to_sender(mint_cap);
    };
    
    // Transfer NFT from USER1 to USER2
    scenario.next_tx(USER1);
    {
        let nft = scenario.take_from_sender<MusicNFT>();
        music_token::transfer_music_nft(nft, USER2, scenario.ctx());
    };
    
    // Verify NFT is now owned by USER2
    scenario.next_tx(USER2);
    {
        let nft = scenario.take_from_sender<MusicNFT>();
        assert!(*music_token::name(&nft) == string::utf8(TEST_NAME), 18);
        scenario.return_to_sender(nft);
    };
    
    scenario.end();
}

// Test update functions
#[test] 
fun test_update_functions() {
    let mut scenario = ts::begin(ADMIN);
    
    // Setup: Initialize and mint NFT
    scenario.next_tx(ADMIN);
    {
        let otw = get_otw_for_testing();
        music_token::test_init(otw, scenario.ctx());
    };
    
    scenario.next_tx(ADMIN);
    {
        let mut mint_cap = scenario.take_from_sender<MintCap>();
        let _nft_id = music_token::mint_music_nft(
            &mut mint_cap,
            TEST_NAME,
            TEST_ARTIST,
            TEST_ALBUM,
            TEST_GENRE,
            TEST_DURATION,
            TEST_RELEASE_YEAR,
            TEST_MUSIC_URL,
            TEST_COVER_ART_URL,
            TEST_DESCRIPTION,
            TEST_TRACK_NUMBER,
            TEST_ROYALTY_PERCENTAGE,
            USER1,
            scenario.ctx()
        );
        scenario.return_to_sender(mint_cap);
    };
    
    // Test update functions
    scenario.next_tx(USER1);
    {
        let mut nft = scenario.take_from_sender<MusicNFT>();
        
        // Update description
        let new_description = b"Updated description";
        music_token::update_description(&mut nft, new_description, scenario.ctx());
        assert!(*music_token::description(&nft) == string::utf8(new_description), 19);
        
        // Update music URL
        let new_music_url = b"https://ipfs.io/ipfs/newmusic123";
        music_token::update_music_url(&mut nft, new_music_url, scenario.ctx());
        assert!(*music_token::music_url(&nft) == url::new_unsafe_from_bytes(new_music_url), 20);
        
        // Update cover art URL
        let new_cover_url = b"https://ipfs.io/ipfs/newcover123";
        music_token::update_cover_art_url(&mut nft, new_cover_url, scenario.ctx());
        assert!(*music_token::cover_art_url(&nft) == url::new_unsafe_from_bytes(new_cover_url), 21);
        
        scenario.return_to_sender(nft);
    };
    
    scenario.end();
}

// Test burn functionality
#[test]
fun test_burn_music_nft() {
    let mut scenario = ts::begin(ADMIN);
    
    // Setup: Initialize and mint NFT
    scenario.next_tx(ADMIN);
    {
        let otw = get_otw_for_testing();
        music_token::test_init(otw, scenario.ctx());
    };
    
    scenario.next_tx(ADMIN);
    {
        let mut mint_cap = scenario.take_from_sender<MintCap>();
        let _nft_id = music_token::mint_music_nft(
            &mut mint_cap,
            TEST_NAME,
            TEST_ARTIST,
            TEST_ALBUM,
            TEST_GENRE,
            TEST_DURATION,
            TEST_RELEASE_YEAR,
            TEST_MUSIC_URL,
            TEST_COVER_ART_URL,
            TEST_DESCRIPTION,
            TEST_TRACK_NUMBER,
            TEST_ROYALTY_PERCENTAGE,
            USER1,
            scenario.ctx()
        );
        scenario.return_to_sender(mint_cap);
    };
    
    // Burn the NFT
    scenario.next_tx(USER1);
    {
        let nft = scenario.take_from_sender<MusicNFT>();
        music_token::burn_music_nft(nft, scenario.ctx());
    };
    
    // Verify NFT no longer exists
    scenario.next_tx(USER1);
    {
        assert!(!scenario.has_most_recent_for_sender<MusicNFT>(), 22);
    };
    
    scenario.end();
}

// Test mint cap transfer
#[test]
fun test_transfer_mint_cap() {
    let mut scenario = ts::begin(ADMIN);
    
    // Initialize
    scenario.next_tx(ADMIN);
    {
        let otw = get_otw_for_testing();
        music_token::test_init(otw, scenario.ctx());
    };
    
    // Transfer mint cap to USER1
    scenario.next_tx(ADMIN);
    {
        let mint_cap = scenario.take_from_sender<MintCap>();
        music_token::transfer_mint_cap(mint_cap, USER1, scenario.ctx());
    };
    
    // Verify USER1 now has the mint cap
    scenario.next_tx(USER1);
    {
        let mint_cap = scenario.take_from_sender<MintCap>();
        let (max_supply, minted_count) = music_token::mint_cap_info(&mint_cap);
        assert!(max_supply == 10000, 23);
        assert!(minted_count == 0, 24);
        scenario.return_to_sender(mint_cap);
    };
    
    scenario.end();
}
